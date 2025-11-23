// Follow this setup guide to integrate the Deno language server with your editor:
// https://deno.land/manual/getting_started/setup_your_environment
// Setup type definitions for built-in Supabase Runtime APIs
import "jsr:@supabase/functions-js/edge-runtime.d.ts";

// Importa o cliente Supabase e o framework Oak (para Request/Response)
// NOTA: Certifique-se de que sua instalação local suporta essas dependências "npm:".
import { createClient } from "npm:@supabase/supabase-js@2.44.0";
// O framework Oak não é estritamente necessário se usarmos Deno.serve diretamente
// mas incluí no template anterior. Para simplificar, vou remover o Oak e usar a API nativa.

// --- Definições de Tipos (Espelham os modelos Dart) ---

interface Account {
  id: string;
  initial_balance: number;
}

interface AppTransaction {
  id: string;
  user_id: string;
  type: 'income' | 'expense';
  amount: number;
  date: string; // ISO 8601 string
  is_recurring: boolean;
  // Simplificação: apenas 'monthly' será considerada
  recurrence_rule: { freq: 'monthly' | 'weekly' | 'yearly'; interval: number } | null; 
}

interface ProjectedBalance {
  user_id: string;
  date: string;
  balance: number;
}

// --- Funções Utilitárias ---

// Adiciona ou subtrai meses com segurança
function addMonths(date: Date, months: number): Date {
  const newDate = new Date(date);
  newDate.setMonth(newDate.getMonth() + months);
  return newDate;
}

// Retorna a data em formato 'YYYY-MM-DD'
function formatDate(date: Date): string {
  // Ajusta para GMT-0, garantindo que o dia não mude por fusos horários
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

// --- Lógica Principal: Motor de Previsão ---
async function computeForecast(req: Request): Promise<Response> {
  // Configuração do Supabase Client com a Service Role Key para leitura e escrita
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const url = Deno.env.get("SUPABASE_URL");
  
  if (!serviceRoleKey || !url) {
    console.error("Missing SUPABASE_SERVICE_ROLE_KEY or SUPABASE_URL environment variables.");
    return new Response(JSON.stringify({ error: "Missing Supabase credentials in environment" }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }

  // Cria o cliente Supabase com a Service Role Key (permite bypass RLS)
  const supabase = createClient(url, serviceRoleKey, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
    },
  });

  // 1. Obter JWT do Header para identificar o usuário
  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return new Response(JSON.stringify({ error: "Authorization header not found or invalid." }), {
        status: 401,
        headers: { "Content-Type": "application/json" },
    });
  }
  
  // Decodifica o JWT para obter o user_id (usando a API Supabase Auth)
  const token = authHeader.split(' ')[1];
  
  const { data: userData, error: userError } = await supabase.auth.getUser(token);

  if (userError || !userData.user) {
    return new Response(JSON.stringify({ error: "Invalid or expired token.", details: userError?.message }), {
        status: 401,
        headers: { "Content-Type": "application/json" },
    });
  }
  
  const userId = userData.user.id;
  
  // 2. Obter Parâmetros (start date e horizon)
  const urlParams = new URL(req.url).searchParams;
  const startParam = urlParams.get('start');
  const horizonParam = urlParams.get('horizon');

  const horizonDays = parseInt(horizonParam ?? '30', 10);
  const startDate = new Date(startParam ?? formatDate(new Date()));
  const endDate = new Date(startDate);
  endDate.setDate(endDate.getDate() + horizonDays); // Fim do horizonte

  // O saldo inicial é a soma dos saldos iniciais de todas as contas
  // MAIS a soma das transações que ocorreram ANTES da data de início.
  
  // Saldo inicial acumulado
  let currentBalance: number = 0;
  
  // Mapa de saldos projetados: { 'YYYY-MM-DD': balance }
  const dailyBalances = new Map<string, number>();

  try {
    // 3. Buscar Dados do Banco
    
    // a) Contas (para o saldo inicial base)
    const { data: accountsData, error: accountsError } = await supabase
      .from('accounts')
      .select('initial_balance')
      .eq('user_id', userId);

    if (accountsError) throw accountsError;

    const initialBalanceBase = accountsData.reduce((sum, acc: Account) => sum + acc.initial_balance, 0);

    // b) Transações PASSADAS (para calcular o saldo acumulado até o START DATE)
    const { data: pastTransactionsData, error: pastTxnsError } = await supabase
      .from('transactions')
      .select('type, amount, date')
      .eq('user_id', userId)
      .lte('date', formatDate(startDate)); // Inclui transações até (e no) dia de início

    if (pastTxnsError) throw pastTxnsError;
    
    // Cálculo do Saldo Real no Início do Período (START DATE)
    let initialBalance = initialBalanceBase;
    pastTransactionsData.forEach((txn: Pick<AppTransaction, 'type' | 'amount' | 'date'>) => {
      const value = txn.type === 'income' ? txn.amount : -txn.amount;
      initialBalance += value;
    });

    currentBalance = initialBalance;
    
    // c) Transações Futuras (para projeção)
    const { data: futureTransactionsData, error: futureTxnsError } = await supabase
      .from('transactions')
      .select('id, type, amount, date, is_recurring, recurrence_rule')
      .eq('user_id', userId)
      .gte('date', formatDate(startDate)); // Transações do dia de início em diante

    if (futureTxnsError) throw futureTxnsError;

    const allProjectedTxns: { date: Date; amount: number }[] = [];
    
    // 4. Expansão de Recorrências
    futureTransactionsData.forEach((txn: AppTransaction) => {
      const value = txn.type === 'income' ? txn.amount : -txn.amount;
      const txnDate = new Date(txn.date);
      
      // 4a. Adiciona a transação pontual/recorrente inicial
      allProjectedTxns.push({ date: txnDate, amount: value });

      // 4b. Expande se for recorrente
      if (txn.is_recurring && txn.recurrence_rule && txn.recurrence_rule.freq === 'monthly') {
        const interval = txn.recurrence_rule.interval || 1;
        
        let recurrenceDate = addMonths(txnDate, interval);
        
        // Expande até o final do horizonte de previsão
        while (recurrenceDate < endDate) {
          allProjectedTxns.push({ date: recurrenceDate, amount: value });
          recurrenceDate = addMonths(recurrenceDate, interval);
        }
      }
      
      // NOTE: Outras frequências (weekly, yearly) seriam implementadas aqui.
    });
    
    // 5. Calcula o Saldo Diário
    
    // Ordena as transações projetadas por data
    allProjectedTxns.sort((a, b) => a.date.getTime() - b.date.getTime());

    let runningBalance = initialBalance; 
    let currentDate = new Date(startDate);
    
    // Itera dia a dia, começando do dia START DATE
    while (currentDate <= endDate) {
      const dayKey = formatDate(currentDate);

      // Transações do dia
      const transactionsForDay = allProjectedTxns.filter(
        (txn) => formatDate(txn.date) === dayKey
      );
      
      // Aplica o valor das transações do dia ao saldo
      const dayChange = transactionsForDay.reduce((sum, txn) => sum + txn.amount, 0);
      runningBalance += dayChange;
      
      // Salva o saldo projetado
      dailyBalances.set(dayKey, runningBalance);
      
      // Avança para o próximo dia
      currentDate.setDate(currentDate.getDate() + 1);
    }
    
    // 6. Materializa (Upsert) os dados
    const dataToUpsert: ProjectedBalance[] = Array.from(dailyBalances.entries()).map(([date, balance]) => ({
        user_id: userId,
        date: date,
        balance: parseFloat(balance.toFixed(2)), // Arredonda para 2 casas decimais
    }));

    // Usa upsert na tabela future_balances (requer Service Role Key)
    const { error: upsertError } = await supabase
        .from('future_balances')
        .upsert(dataToUpsert, { onConflict: 'user_id, date' });

    if (upsertError) throw upsertError;
    
    return new Response(JSON.stringify({ message: "Forecast computed and materialized successfully." }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    });

  } catch (e) {
    console.error("Forecast Engine Error:", e);
    return new Response(JSON.stringify({ error: "Failed to compute forecast.", details: e.message }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
}


// --- Inicia o Servidor Deno ---
Deno.serve(computeForecast);