import 'package:finance_app/core/providers.dart';
import 'package:finance_app/domain/entities/account.dart';
import 'package:finance_app/presentation/widgets/forecast_chart_card.dart';
import 'package:finance_app/presentation/widgets/transaction_form_dialog.dart';
import 'package:finance_app/presentation/services/alert_service.dart';
import 'package:finance_app/presentation/widgets/loading_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const typeTranslations = {
    'checking': 'Conta Corrente',
    'savings': 'Poupança',
    'credit_card': 'Cartão de Crédito',
    'cash': 'Dinheiro (Espécie)',
  };

  Future<void> _showAddAccountDialog(BuildContext context, WidgetRef ref) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final balanceController = TextEditingController();
    String? selectedType;

    const accountTypes = ['checking', 'savings', 'credit_card', 'cash'];

    final bool? result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        bool isSaving = false;
        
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
                        final translatedName = typeTranslations[type] ?? type;
                        return DropdownMenuItem(value: type, child: Text(translatedName));
                      }).toList(),
                      onChanged: (value) {
                        setStateInDialog(() {
                          selectedType = value;
                        });
                      },
                      validator: (value) => value == null ? 'Campo obrigatório' : null,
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
                        if (value == null || value.isEmpty) return 'Campo obrigatório';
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
                  onPressed: isSaving ? null : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancelar'),
                ),
                LoadingButton(
                  onPressed: () async {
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
                        
                        Navigator.pop(dialogContext, true);
                        
                        ToastNotification.show(
                          context: context,
                          message: 'Conta criada com sucesso!',
                          type: AlertType.success,
                        );

                      } catch (e) {
                        Navigator.pop(dialogContext, false);
                        
                        await AlertService.error(
                          context: context,
                          title: 'Erro ao criar conta',
                          message: e.toString(),
                        );
                      }
                    }
                  },
                  isLoading: isSaving,
                  label: 'Salvar',
                  icon: Icons.save,
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      ref.invalidate(accountsProvider);
      ref.invalidate(allTransactionsProvider);
    }
  }

  void _showTransactionSelectionDialog(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountsProvider);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Onde deseja registrar a transação?'),
          content: SingleChildScrollView(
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

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.account_balance_wallet_outlined, color: Colors.deepPurple),
                      title: const Text('Criar Nova Conta'),
                      trailing: const Icon(Icons.add_circle_outline),
                      onTap: () {
                        Navigator.pop(dialogContext);
                        _showAddAccountDialog(context, ref);
                      },
                    ),
                    const Divider(height: 1),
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
                              Navigator.pop(dialogContext);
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

  Widget _buildActionButtons(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Expanded(
            child: ElevatedButton.icon(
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
    final accountsAsync = ref.watch(accountsProvider);
    final currencyFormat = NumberFormat.simpleCurrency(locale: 'pt_BR', name: 'BRL');

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(accountsProvider);
        ref.invalidate(allTransactionsProvider);
        
        ToastNotification.show(
          context: context,
          message: 'Dados atualizados!',
          type: AlertType.info,
        );
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dashboard',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 24),

            TotalBalanceCard(currencyFormat: currencyFormat),
            ForecastChartCard(currencyFormat: currencyFormat),
            _buildActionButtons(context, ref),

            const SizedBox(height: 16),
            Text(
              'Suas Contas',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            accountsAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(40.0),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, stack) => Center(
                child: Column(
                  children: [
                    Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
                    const SizedBox(height: 16),
                    Text('Erro ao carregar contas: $err'),
                  ],
                ),
              ),
              data: (accounts) {
                if (accounts.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Crie uma conta usando o botão "Nova Conta" acima.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 300,
                    childAspectRatio: 2.5,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: accounts.length,
                  itemBuilder: (context, index) {
                    final Account account = accounts[index];
                    final balanceColor = account.initialBalance >= 0
                        ? Colors.green.shade700
                        : Colors.red.shade700;

                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: InkWell(
                        onTap: () {
                          context.go('/home/account/${account.id}');
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _getIconForAccountType(account.type),
                                    color: Colors.deepPurple,
                                    size: 28,
                                  ),
                                  const Spacer(),
                                  Icon(
                                    Icons.arrow_forward_ios,
                                    size: 16,
                                    color: Colors.grey.shade400,
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    account.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    typeTranslations[account.type] ?? account.type,
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    currencyFormat.format(account.initialBalance),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: balanceColor,
                                      fontSize: 18,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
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
      margin: const EdgeInsets.only(bottom: 16),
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