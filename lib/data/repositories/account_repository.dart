import 'package:finance_app/domain/entities/account.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// Note que não importamos mais 'flutter_riverpod' ou 'core/providers' aqui.

// Interface (Abstração) do Repositório
abstract class IAccountRepository {
  Future<List<Account>> getAccounts();
  Future<void> createAccount({
    required String name,
    required String type,
    required double initialBalance,
  });
  // Future<void> updateAccount(Account account);
  // Future<void> deleteAccount(String id);
}

// Implementação do Repositório
class AccountRepository implements IAccountRepository {
  final SupabaseClient _client;

  AccountRepository(this._client);

  @override
  Future<List<Account>> getAccounts() async {
    try {
      // RLS cuida da filtragem
      final response = await _client
          .from('accounts')
          .select()
          .order('created_at', ascending: true);

      final accounts = response.map((data) => Account.fromMap(data)).toList();
      return accounts;
    } on PostgrestException catch (e) {
      print('Erro ao buscar contas: $e');
      return [];
    } catch (e) {
      print('Erro inesperado: $e');
      return [];
    }
  }

  @override
  Future<void> createAccount({
    required String name,
    required String type,
    required double initialBalance,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw Exception('Usuário não está autenticado.');
      }

      // Monta o objeto para inserção
      final newAccount = {
        'user_id': user.id,
        'name': name,
        'type': type,
        'initial_balance': initialBalance,
        'currency': 'BRL', // Padrão, conforme arquitetura
      };

      // Insere no Supabase
      await _client.from('accounts').insert(newAccount);

    } on PostgrestException catch (e) {
      print('Erro ao criar conta: $e');
      // Re-lança o erro para a UI poder tratar
      throw Exception('Erro ao salvar no banco de dados: ${e.message}');
    } catch (e) {
      print('Erro inesperado ao criar conta: $e');
      throw Exception('Erro inesperado: $e');
    }
  }
}

// --- TODOS OS PROVEDORES FORAM REMOVIDOS DAQUI ---
// Eles agora vivem exclusivamente em 'lib/core/providers.dart'