import 'package:finance_app/domain/entities/app_transaction.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class ITransactionRepository {
  Future<List<AppTransaction>> getAllTransactions();
  Future<void> createTransaction({
    required String accountId,
    required String? categoryId,
    required String type, // 'income' ou 'expense'
    required String title,
    required double amount, // Valor (sempre positivo)
    required DateTime date,
  });
}

class TransactionRepository implements ITransactionRepository {
  final SupabaseClient _client;

  TransactionRepository(this._client);

  @override
  Future<List<AppTransaction>> getAllTransactions() async {
    try {
      // RLS cuida da filtragem
      final response = await _client
          .from('transactions')
          .select()
          .order('date', ascending: false);
      return response.map((data) => AppTransaction.fromMap(data)).toList();
    } catch (e) {
      print('Erro ao buscar transações: $e');
      return [];
    }
  }

  @override
  Future<void> createTransaction({
    required String accountId,
    required String? categoryId,
    required String type,
    required String title,
    required double amount,
    required DateTime date,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw Exception('Usuário não está autenticado.');
      }

      final newTransaction = {
        'user_id': user.id,
        'account_id': accountId,
        'category_id': categoryId,
        'type': type,
        'title': title,
        'amount': amount.abs(), // Garante que é sempre positivo
        'date': date.toIso8601String(),
      };

      await _client.from('transactions').insert(newTransaction);
    } on PostgrestException catch (e) {
      print('Erro ao criar transação: $e');
      throw Exception('Erro ao salvar no banco de dados: ${e.message}');
    } catch (e) {
      print('Erro inesperado ao criar transação: $e');
      throw Exception('Erro inesperado: $e');
    }
  }
}