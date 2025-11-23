import 'package:finance_app/core/providers.dart';
import 'package:finance_app/domain/entities/app_transaction.dart';
import 'package:finance_app/presentation/widgets/transaction_form_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class AccountDetailScreen extends ConsumerWidget {
  final String accountId;
  const AccountDetailScreen({super.key, required this.accountId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Observa o provider da conta específica (se existir)
    final accountAsync = ref.watch(accountsProvider).whenData(
          (accounts) => accounts.firstWhere((a) => a.id == accountId),
        );
    
    // Observa o provider que FILTRA as transações para esta conta
    final transactions = ref.watch(accountTransactionsProvider(accountId));
    
    final currencyFormat = NumberFormat.simpleCurrency(locale: 'pt_BR', name: 'BRL');

    return Scaffold(
      appBar: AppBar(
        // Mostra o nome da conta quando carregar
        title: Text(accountAsync.value?.name ?? 'Carregando...'),
        backgroundColor: Colors.deepPurple.shade50,
        elevation: 1,
      ),
      body: Column(
        children: [
          // --- ESTÉTICA: Card de Saldo da Conta Específica ---
          AccountBalanceCard(
            currencyFormat: currencyFormat, 
            accountId: accountId
          ),

          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Transações',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),

          // --- ESTÉTICA: Lista de Transações com Cards ---
          Expanded(
            child: transactions.isEmpty
                ? const Center(child: Text('Nenhuma transação encontrada.'))
                : ListView.separated(
                    itemCount: transactions.length,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final AppTransaction txn = transactions[index];
                      final isIncome = txn.type == 'income';
                      final color = isIncome ? Colors.green.shade700 : Colors.red.shade700;
                      final sign = isIncome ? '+' : '-';

                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isIncome ? Colors.green.shade50 : Colors.red.shade50,
                            child: Icon(
                              isIncome ? Icons.arrow_upward : Icons.arrow_downward,
                              color: color,
                              size: 20,
                            ),
                          ),
                          title: Text(txn.title, style: const TextStyle(fontWeight: FontWeight.w500)),
                          subtitle: Text(DateFormat('dd/MM/yyyy').format(txn.date)),
                          trailing: Text(
                            '$sign ${currencyFormat.format(txn.amount)}',
                            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Abre o diálogo para criar transação
          showDialog(
            context: context,
            builder: (dialogContext) => TransactionFormDialog(
              accountId: accountId,
            ),
          );
        },
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}


// --- WIDGET DO SALDO DESTA CONTA ---
class AccountBalanceCard extends ConsumerWidget {
  const AccountBalanceCard({
    super.key,
    required this.currencyFormat,
    required this.accountId,
  });

  final NumberFormat currencyFormat;
  final String accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Usa o NOVO provider para o saldo específico
    final balance = ref.watch(accountSpecificBalanceProvider(accountId));
    final balanceAsync = ref.watch(allTransactionsProvider); // Para loading
    final color = balance >= 0 ? Colors.green.shade700 : Colors.red.shade700;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'SALDO NESTA CONTA',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),

            balanceAsync.when(
              loading: () => const CircularProgressIndicator(),
              error: (e,s) => const Text('Erro', style: TextStyle(color: Colors.red)),
              data: (_) {
                 return Text(
                  currencyFormat.format(balance),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                );
              }
            ),
          ],
        ),
      ),
    );
  }
}