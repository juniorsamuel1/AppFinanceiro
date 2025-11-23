
# Arquitetura Completa — App de Gestão Financeira com Previsão de Saldos

**Versão:** 1.0  
**Data:** 2025-11-16  
**Autor:** Samuel Júnior da Silva

---

## Sumário
1. Visão Geral
2. Tecnologias e Justificativa
3. Desenho Macro da Arquitetura
4. Frontend (Flutter)
5. Backend (Supabase)
6. Banco de Dados — Schema e descrições
7. Motor de Previsão Financeira (Forecast Engine)
8. Fluxos de API e Edge Functions
9. Persistência e Cache Offline
10. Segurança e RLS
11. Notificações e Cron Jobs
12. Deploy, Infra e Custos Iniciais
13. Roadmap de Implementação
14. Apêndice: Pseudocódigo e Exemplo de JSON de Projeção

---

## 1. Visão Geral
Este documento descreve a arquitetura completa para um aplicativo multiplataforma (iOS, Android, Web) para gestão financeira pessoal com foco em **previsibilidade futura de saldos**. O objetivo é prover especificação técnica clara para desenvolvimento do MVP e iterar em direção a features premium.

Principais características:
- Multiplataforma com **um único código** (Flutter).
- Backend serverless com **Supabase** (PostgreSQL, Auth, Storage).
- Motor de previsão que expande parcelamentos/recorrências e calcula saldo dia-a-dia.
- Escopo inicial sem Open Finance; webhooks ou uso de IA. Iniciar pela versão web.

---

## 2. Tecnologias e Justificativa
- **Frontend:** Flutter (Dart) — única base para iOS, Android e Web.
- **State management:** Riverpod (ou Bloc) — testabilidade e separação de responsabilidades.
- **Cache/Local DB:** Drift (SQLite) ou Hive — persistência offline e performance.
- **Backend / Auth / DB:** Supabase (Postgres) — suporte nativo a Row Level Security, Storage, Functions.
- **Serverless functions:** Supabase Edge Functions (Deno/Node) — cálculos pesados, geração de projeções on-demand.
- **CI/CD / Hosting:** Vercel/Cloudflare Pages (web), App Store / Play Store (mobile).
- **Observability:** Sentry/Crashlytics; Supabase analytics.

Justificativa: Emparelha rapidez de desenvolvimento (Flutter) com robustez relacional (Postgres) necessária para projeções e consultas complexas.

---

## 3. Desenho Macro da Arquitetura
```
[Flutter App (iOS/Android/Web)]
  ⇅
  Supabase SDK (Auth, Postgres, Storage)
  ⇅
  Supabase DB (Postgres)  <-- Supabase Edge Functions --> Financial Forecast Engine
  ⇅
  Cache local (Drift/Hive) & Isolates (cálculos no client)
```

Componentes principais:
- Frontend: UI, controllers, caching, requests.
- Backend: API via Supabase; edge functions para projeções e regras.
- DB: Tabelas transacionais e tabelas materializadas de projeção.
- Background: CRON para reprocessamento e geração de relatórios.

---

## 4. Frontend (Flutter) — Estrutura e Padrões
Estrutura de pastas sugerida (Clean Architecture):
```
/lib
  /core
  /data
    /datasources
      remote_supabase.dart
      local_drift.dart
    /repositories
  /domain
    /entities
    /usecases
  /presentation
    /providers (riverpod)
    /pages
    /widgets
  /utils
```

Boas práticas:
- **Isolates** para cálculos extensos (previsões > 30 dias).
- **Repository pattern** para separar datasource de regras de negócio.
- **DTOs e mappers** entre Postgres JSONB e entidades do app.
- UI: widgets renderizados com `ListView.builder`, otimizações com `keepAlive` e lazy loading.

API consumida pelo frontend:
- `/events` -> CRUD de transações e regras
- `/forecast/daily?start=YYYY-MM-DD&horizon=90`
- `/forecast/monthly?horizon_months=12`

Frontend não faz cálculos de projeção complexos por padrão — consome projeção do backend. Pode rodar projeção localmente como fallback (isolates) quando offline.

---

## 5. Backend (Supabase) — Funções e Responsabilidades
- **Auth:** Supabase Auth (email, OAuth: Google/Apple).
- **Database:** Postgres com RLS.
- **Storage:** arquivos (comprovantes, imagens).
- **Edge Functions:**
  - `events.sync` — endpoint que cria/atualiza eventos transacionais e aciona recompute incremental.
  - `forecast.compute_daily` — gera projeção diária (horizonte configurável).
  - `forecast.compute_monthly` — extrai mês a mês para o horizonte visual.
  - `alerts.evaluate` — avalia regras de risco e cria notificações.
  - `export.csv` — gera relatórios/exports.

Design:
- As functions expõem endpoints HTTP seguros (Bearer token via Supabase JWT).
- O backend grava os eventos brutos e aciona geração incremental de projeção.

---

## 6. Banco de Dados — Schema e Descrições
Tabelas essenciais (campos principais):

### users
- id (uuid, PK)
- email (text)
- name (text)
- created_at (timestamptz)

### accounts
- id (uuid, PK)
- user_id (uuid, FK -> users.id)
- name (text)
- type (enum: checking,savings,credit_card,cash)
- initial_balance (numeric)
- current_balance (numeric)
- currency (text)
- created_at

### categories
- id (uuid)
- user_id (uuid nullable) -- null = global category
- name (text)
- icon (text)
- color (text)
- type (enum: income, expense)

### transactions (eventos brutos)
- id (uuid)
- user_id (uuid)
- account_id (uuid)
- type (enum: income, expense)
- title (text)
- amount (numeric) -- positive for income, negative for expense (ou separate sign)
- date (date) -- data do lançamento / primeiro pagamento
- is_recurring (boolean)
- recurrence_rule (jsonb) -- ex: { "freq": "monthly", "bymonthday": 5, "interval": 1 }
- is_installment (boolean)
- installment_info (jsonb) -- ex: { "total": 12, "current": 1, "group_id": "uuid" }
- metadata (jsonb) -- observações, tags, anexo_id
- created_at (timestamptz)

### future_entries (lançamentos expandidos pós-expansão)
- id
- user_id
- date
- amount
- source_transaction_id
- description
- created_at

### future_balances (projeção diária materializada)
- id
- user_id
- date
- balance (numeric)
- generated_at (timestamptz)

### monthly_balances
- id
- user_id
- month (YYYY-MM)
- month_end_balance (numeric)
- risk_level (int) -- 0: safe, 1: atenção, 2: crítico
- generated_at

### alerts
- id
- user_id
- type (enum)
- message
- reference_date
- read (bool)
- created_at

Índices:
- `idx_transactions_user_date` (user_id, date)
- `idx_future_balances_user_date` (user_id, date)

RLS:
- Política padrão: `user_id = auth.uid()`

---

## 7. Motor de Previsão Financeira (Forecast Engine)
### Objetivo:
Gerar uma linha do tempo de saldos (dia a dia) a partir do saldo inicial + expansão de eventos (parcelas, recorrências, pontuais).

### Etapas:
1. **Saldo inicial**: soma dos `accounts.initial_balance` (ou `current_balance`) do usuário.
2. **Coleta de eventos brutos**: `transactions` com data >= hoje ou recorrentes.
3. **Expansão de eventos**:
   - Parcelas: gerar N registros — cada parcela com sua data e valor.
   - Recorrências: usar regra iCal-like (freq, interval, byMonthDay) para expandir dentro do horizonte.
4. **Construção do calendário**: lista de datas de `hoje` até `hoje + horizonte`.
5. **Iteração acumulativa**:
```
saldo[hoje] = saldo_inicial
para cada dia d em calendario_asc:
    saldo[d] = saldo[d-1] + sum(lancamentos_em_d)
```
6. **Persistência**: gravar `future_entries` e `future_balances` (apenas dias com alteração ou todos os dias).
7. **Derivar monthly_balances**: saldo do último dia de cada mês no horizonte.

### Regras importantes:
- Parcelas e recorrências ocupam "comprometimento futuro".
- Gastos em cartões podem ter fechamento/vencimento diferentes (se modelado, considerar).
- Ajustes e edições devem disparar recompute incremental (apenas a partir da data alterada).

### Pseudocódigo completo está no apêndice.

---

## 8. Fluxos de API e Edge Functions
Principais endpoints:

- `POST /events` — cria/edita transação
  - valida body
  - salva em `transactions`
  - aciona recompute incremental (passando `min_date = min(existing_date, new_date)`)

- `GET /forecast/daily?start=YYYY-MM-DD&horizon=90`
  - retorna JSON `{ "YYYY-MM-DD": balance }`
  - cache: TTL curto (ex: 2 minutos) e revalidação por writes

- `GET /forecast/monthly?horizon_months=12`
  - retorna matriz mês x dia ou resumo mensal

- `GET /transactions?from=YYYY-MM-DD&to=YYYY-MM-DD`
  - listagem para a UI

- `GET /exports/csv?from=...` — gera CSV assíncrono

Edge functions responsabilidades:
- executar cálculo de projeção (ponto único)
- enviar notificações (via push) com base em `alerts`
- gerar relatórios agendados

---

## 9. Persistência e Cache Offline
- **Local DB:** Drift (SQLite) para sincronização offline e leitura rápida.
- **Estratégia de sincronização:**
  - Mudanças locais criam uma "pending queue" com operações CRUD.
  - Ao reconectar, enviar `events.sync` com lote de operações.
  - Receber resposta com `generated_at` e `version` para reconciliar.
- **Cache de projeção:** salvar `future_balances` localmente para exibir instantaneamente.

---

## 10. Segurança e RLS
- Supabase Auth com tokens JWT.
- Row Level Security implementada em cada tabela sensível:
  - Exemplo de policy nas tabelas:
    - `CREATE POLICY "users_select" ON transactions FOR ALL USING (user_id = auth.uid())`
- HTTPS obrigatório.
- Armazenamento de anexos restrito por bucket com políticas de leitura/escrita.

---

## 11. Notificações e Cron Jobs
Cron jobs agendados (Supabase scheduled functions / external cron):
- **Diário (03:00):** reprocessar projeções para usuários com alterações recentes (ou em lote).
- **Mensal (00:15 dia 1):** fechar mês, gerar relatório e limpar caches.
- **Alerta em tempo real:** quando `events.sync` cria risco dentro de X dias -> gerar `alerts` e disparar push.

Push notifications:
- Expo Push (se usar Expo) ou Firebase Cloud Messaging (FCM) + APNs para iOS.

---

## 12. Deploy, Infra e Custos Iniciais
Estimativa inicial (MVP):
- Supabase (Plano gratuito -> Starter): R$ 0 – R$ 200 / mês (dependendo uso)
- Auth + Storage: incluídos nos planos
- Edge Functions: custo variável (observar limites)
- CI/CD e hosting web: Vercel/Cloudflare Pages (grátis -> R$ 0–50)
- Custo de SDKs e APIs adicionais (IA no futuro): variável

Considerações:
- Monitorar consultas pesadas no Postgres; usar índices e compactação.
- Recalcular projeções incrementalmente para reduzir custo de processamento.

---

## 13. Roadmap de Implementação (60 dias)
**Semana 1**
- Setup infra (Supabase project)
- Auth & modelo users/accounts
- Flutter skeleton (auth + accounts CRUD)
**Semana 2**
- transactions CRUD
- parcelamento básico e recorrência UI
- Drift local cache
**Semana 3**
- Implementar Edge Function `forecast.compute_daily`
- Integrar chamada de projeção ao frontend
- Exibir dashboard com saldo atual + previsão 30 dias
**Semana 4**
- Horizonte de saldos (mensal)
- Alerts e notificações básicas
- Polimento UI/UX
**Semana 5–6**
- Web build, testes E2E, correções, otimizações de custo
- Preparar lançamento Beta

---

## 14. Apêndice: Pseudocódigo e Exemplo de JSON

### Pseudocódigo (simplificado)
```python
def compute_daily_projection(user_id, start_date, horizon_days=90):
    saldo_inicial = sum_accounts_balance(user_id)
    events = fetch_transactions(user_id, from_date=start_date)
    future_entries = expand_events(events, start_date, horizon_days)
    calendar = [start_date + i days for i in range(horizon_days+1)]
    balances = {}
    current_balance = saldo_inicial
    for d in calendar:
        day_sum = sum(e.amount for e in future_entries if e.date == d)
        current_balance = current_balance + day_sum
        balances[d.isoformat()] = round(current_balance, 2)
    persist_future_balances(user_id, balances)
    return balances
```

### Exemplo de JSON (forecast/daily)
```json
{
  "user_id": "uuid-abc",
  "generated_at": "2025-11-16T11:40:00Z",
  "start_date": "2025-11-16",
  "horizon_days": 90,
  "balances": {
    "2025-11-16": 3511.40,
    "2025-11-17": 3304.73,
    "2025-11-18": 3098.06
  }
}
```

---

### Observações finais
- Este documento cobre a arquitetura necessária para lançar um MVP robusto e escalável.
- Posso gerar diagramas ERD e sequência (Mermaid ou PNG), bem como um **arquivo Markdown pronto para inclusão no repositório**.

---
