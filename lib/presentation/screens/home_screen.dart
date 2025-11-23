import 'package:finance_app/core/providers.dart';
import 'package:finance_app/domain/entities/account.dart';
import 'package:finance_app/presentation/widgets/forecast_chart_card.dart';
import 'package:finance_app/presentation/widgets/transaction_form_dialog.dart'; 
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  // Mapeamento de tradução para os tipos de conta (acessível por toda a classe)
  static const typeTranslations = {
    'checking': 'Conta Corrente',
    'savings': 'Poupança',
    'credit_card': 'Cartão de Crédito',
    'cash': 'Dinheiro (Espécie)',
  };

  // Função para mostrar o diálogo de Adicionar Conta
  Future<void> _showAddAccountDialog(BuildContext context, WidgetRef ref) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final balanceController = TextEditingController();
    String? selectedType; // Para o Dropdown
    bool isSaving = false;

    const accountTypes = ['checking', 'savings', 'credit_card', 'cash'];

    // Usa showDialog e armazena o resultado
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateInDialog) {
            return AlertDialog(
              title: const Text('Nova Conta'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Nome da Conta'),
                      validator: (value) =>
                          value == null || value.isEmpty ? 'Campo obrigatório' : null,
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      value: selectedType,
                      decoration: const InputDecoration(labelText: 'Tipo de Conta'),
                      hint: const Text('Selecione um tipo'),
                      items: accountTypes.map((type) {
                        // Aplica a tradução
                        final translatedName = typeTranslations[type] ?? type;
                        return DropdownMenuItem(value: type, child: Text(translatedName));
                      }).toList(),
                      onChanged: (value) {
                        setStateInDialog(() {
                          selectedType = value;
                        });
                      },
                      validator: (value) =>
                          value == null ? 'Campo obrigatório' : null,
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: balanceController,
                      decoration: const InputDecoration(
                        labelText: 'Saldo Inicial (R\$)',
                        hintText: 'Ex: 150.50',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Campo obrigatório';
                        }
                        if (double.tryParse(value.replaceAll(',', '.')) == null) {
                          return 'Valor inválido';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false), // Fecha e retorna FALSE
                  child: const Text('Cancelar'),
                ),

                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (formKey.currentState?.validate() ?? false) {
                            setStateInDialog(() {
                              isSaving = true;
                            });

                            try {
                              await ref.read(accountRepositoryProvider).createAccount(
                                    name: nameController.text,
                                    type: selectedType!,
                                    initialBalance: double.parse(
                                      balanceController.text.replaceAll(',', '.'),
                                    ),
                                  );
                              
                              // Retorna TRUE para o Navigator.pop(context) principal
                              Navigator.pop(dialogContext, true); 

                            } catch (e) {
                              Navigator.pop(dialogContext, false); // Fecha e retorna FALSE em caso de erro
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Erro ao salvar conta: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );

    // ACIONA O REFRESH APÓS O DIÁLOGO FECHAR
    if (result == true) {
      ref.invalidate(accountsProvider);
      // Invalida o provider de transações também, pois a criação da conta
      // pode afetar o saldo total.
      ref.invalidate(allTransactionsProvider);
    }
  }

  // --- LÓGICA DE SELEÇÃO DE CONTA PARA LANÇAMENTO ---
  void _showTransactionSelectionDialog(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountsProvider);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Onde deseja registrar a transação?'),
          content: SingleChildScrollView( // Garante que o conteúdo seja rolável para evitar crash
            child: accountsAsync.when(
              loading: () => const SizedBox(
                height: 100, 
                child: Center(child: CircularProgressIndicator())
              ),
              error: (err, stack) => Text('Erro ao carregar contas: $err'),
              data: (accounts) {
                if (accounts.isEmpty) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Nenhuma conta disponível. Crie uma nova conta.'),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          _showAddAccountDialog(context, ref);
                        },
                        icon: const Icon(Icons.account_balance_wallet_outlined),
                        label: const Text('Criar Nova Conta'),
                      ),
                    ],
                  );
                }

                // Conteúdo principal: Lista de contas e opção de nova conta
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Botão para Adicionar Nova Conta (no topo)
                    ListTile(
                      leading: const Icon(Icons.account_balance_wallet_outlined, color: Colors.deepPurple),
                      title: const Text('Criar Nova Conta'),
                      trailing: const Icon(Icons.add_circle_outline),
                      onTap: () {
                        Navigator.pop(dialogContext); // Fecha o dialog
                        _showAddAccountDialog(context, ref); // Abre o modal de nova conta
                      },
                    ),
                    const Divider(height: 1),
                    
                    // Lista de Contas Existentes
                    // Usamos SizedBox para fornecer uma restrição de altura explícita, resolvendo o erro RenderBox
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.4, 
                      child: ListView.builder(
                        itemCount: accounts.length,
                        itemBuilder: (context, index) {
                          final Account account = accounts[index];
                          return ListTile(
                            title: Text(account.name),
                            subtitle: Text(typeTranslations[account.type] ?? account.type),
                            leading: Icon(_getIconForAccountType(account.type), color: Colors.deepPurple),
                            onTap: () {
                              Navigator.pop(dialogContext); // Fecha o dialog
                              // Abre o modal de transação para a conta selecionada
                              showDialog(
                                context: context,
                                builder: (innerDialogContext) => TransactionFormDialog(
                                  accountId: account.id,
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  // --- NOVO WIDGET PARA OS BOTÕES DE AÇÃO NA HOME ---
  Widget _buildActionButtons(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Expanded(
            child: ElevatedButton.icon(
              // Ação: Abre o modal de Nova Conta
              onPressed: () => _showAddAccountDialog(context, ref),
              icon: const Icon(Icons.account_balance_wallet_outlined, size: 20),
              label: const Text('Nova Conta'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              // Ação: Abre o modal de Seleção/Lançamento
              onPressed: () => _showTransactionSelectionDialog(context, ref),
              icon: const Icon(Icons.add_circle_outline, size: 20),
              label: const Text('Novo Lançamento'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(supabaseProvider).auth.currentUser;
    final accountsAsync = ref.watch(accountsProvider);
    final currencyFormat =
        NumberFormat.simpleCurrency(locale: 'pt_BR', name: 'BRL');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bem-vindo,',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70),
            ),
            Text(
              user?.email ?? 'Usuário',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              await ref.read(supabaseProvider).auth.signOut();
            },
          ),
          const SizedBox(width: 8),
        ],
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.deepPurple, Colors.purpleAccent],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(accountsProvider);
          ref.invalidate(allTransactionsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(), // Garante que o refresh funcione
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TotalBalanceCard(currencyFormat: currencyFormat),
              
              // --- GRÁFICO DE PREVISÃO ---
              ForecastChartCard(currencyFormat: currencyFormat),
              // --------------------------
              
              // --- NOVOS BOTÕES DE AÇÃO INDEPENDENTES (SOLUÇÃO DE FLUXO) ---
              _buildActionButtons(context, ref),
              // -------------------------------------------------------------

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Text(
                  'Suas Contas',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),

              // Lista de Contas (Não usamos Expanded aqui por causa do SingleChildScrollView)
              accountsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, stack) => Center(
                  child: Text('Erro ao carregar contas: $err'),
                ),
                data: (accounts) {
                  if (accounts.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Text(
                          'Crie uma conta usando o botão "Nova Conta" acima.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true, // Importante quando dentro de SingleChildScrollView
                    physics: const NeverScrollableScrollPhysics(), // Deixa o SingleChildScrollView gerenciar a rolagem
                    itemCount: accounts.length,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final Account account = accounts[index];
                      final balanceColor = account.initialBalance >= 0
                          ? Colors.green.shade700
                          : Colors.red.shade700;

                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                          leading: CircleAvatar(
                            backgroundColor: Colors.deepPurple.shade50,
                            child: Icon(
                              _getIconForAccountType(account.type),
                              color: Colors.deepPurple,
                            ),
                          ),
                          title: Text(account.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(typeTranslations[account.type] ?? account.type, style: const TextStyle(color: Colors.grey)),
                          trailing: Text(
                            currencyFormat.format(account.initialBalance),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: balanceColor,
                              fontSize: 16,
                            ),
                          ),
                          onTap: () {
                            context.go('/home/account/${account.id}');
                          },
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 80), // Espaço extra
            ],
          ),
        ),
      ),
      // FAB Removido
    );
  }

  IconData _getIconForAccountType(String type) {
    switch (type) {
      case 'checking':
        return Icons.account_balance;
      case 'savings':
        return Icons.savings;
      case 'credit_card':
        return Icons.credit_card;
      case 'cash':
        return Icons.money;
      default:
        return Icons.circle;
    }
  }
}

class TotalBalanceCard extends ConsumerWidget {
  const TotalBalanceCard({
    super.key,
    required this.currencyFormat,
  });

  final NumberFormat currencyFormat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalBalance = ref.watch(totalBalanceProvider);
    final totalBalanceAsync = ref.watch(allTransactionsProvider);

    return Card(
      elevation: 6,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple.shade700, Colors.deepPurple.shade400],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                'SALDO TOTAL ATUAL',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              totalBalanceAsync.when(
                loading: () => const CircularProgressIndicator(color: Colors.white),
                error: (e,s) => const Text('Erro', style: TextStyle(color: Colors.redAccent)),
                data: (_) {
                   final color = totalBalance >= 0 ? Colors.greenAccent.shade400 : Colors.redAccent.shade400;
                   return Text(
                    currencyFormat.format(totalBalance),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  );
                }
              ),
            ],
          ),
        ),
      ),
    );
  }
}