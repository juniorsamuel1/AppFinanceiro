import 'package:finance_app/data/repositories/account_repository.dart';
import 'package:finance_app/data/repositories/category_repository.dart';
import 'package:finance_app/data/repositories/transaction_repository.dart';
import 'package:finance_app/data/repositories/forecast_repository.dart'; // Motor de previsão
import 'package:finance_app/domain/entities/account.dart';
import 'package:finance_app/domain/entities/app_transaction.dart';
import 'package:finance_app/domain/entities/category.dart';
import 'package:finance_app/domain/entities/projected_balance.dart'; // Modelo de saldo projetado
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// --- Provedores de Clientes/Serviços ---
final supabaseProvider = Provider((ref) => Supabase.instance.client);

final authStreamProvider = StreamProvider<AuthState>((ref) {
  final supabase = ref.watch(supabaseProvider);
  return supabase.auth.onAuthStateChange;
});

// --- Provedores de Repositório ---
final accountRepositoryProvider = Provider<IAccountRepository>((ref) {
  final client = ref.watch(supabaseProvider);
  return AccountRepository(client);
});

final categoryRepositoryProvider = Provider<ICategoryRepository>((ref) {
  final client = ref.watch(supabaseProvider);
  return CategoryRepository(client);
});

final transactionRepositoryProvider = Provider<ITransactionRepository>((ref) {
  final client = ref.watch(supabaseProvider);
  return TransactionRepository(client);
});

final forecastRepositoryProvider = Provider<IForecastRepository>((ref) {
  final client = ref.watch(supabaseProvider);
  return ForecastRepository(client);
});

// --- Provedores de DADOS (FutureProviders) ---

final accountsProvider = FutureProvider<List<Account>>((ref) {
  print('Buscando contas...');
  return ref.watch(accountRepositoryProvider).getAccounts();
});

final categoriesProvider = FutureProvider<List<Category>>((ref) {
  print('Buscando categorias (espécies)...');
  return ref.watch(categoryRepositoryProvider).getCategories();
});

final categoryGroupsProvider = FutureProvider<List<CategoryGroup>>((ref) {
  print('Buscando grupos de categorias (gêneros)...');
  return ref.watch(categoryRepositoryProvider).getCategoryGroups();
});


// Busca TODAS as transações (para cálculos globais)
final allTransactionsProvider = FutureProvider<List<AppTransaction>>((ref) {
  print('Buscando TODAS as transações...');
  return ref.watch(transactionRepositoryProvider).getAllTransactions();
});

// --- Provedor de Previsão Diária (30 dias) ---
final dailyForecastProvider = FutureProvider<List<ProjectedBalance>>((ref) async {
  // Horizon de 30 dias para o MVP, conforme arquitetura
  const int horizonDays = 30;
  final repository = ref.watch(forecastRepositoryProvider);

  // 1. Primeiramente, roda o motor para garantir que os dados estejam materializados
  try {
    // Força a execução da Edge Function
    await repository.runForecastEngine(horizonDays);
  } catch (e) {
    print('ATENÇÃO: Não foi possível rodar o Forecast Engine. O erro será tratado abaixo.');
    // Deixa o erro passar ou assume que os dados antigos estão lá
  }

  // 2. Busca os dados materializados
  return repository.getDailyForecast(horizonDays);
});


// --- Provedores de Estado DERIVADO (Providers) ---

// Calcula o Saldo Total (Mini-Forecast Engine v1)
final totalBalanceProvider = Provider<double>((ref) {
  final accountsAsync = ref.watch(accountsProvider);
  final transactionsAsync = ref.watch(allTransactionsProvider);

  if (accountsAsync.isLoading || transactionsAsync.isLoading) return 0.0;
  if (accountsAsync.hasError || transactionsAsync.hasError) return 0.0;

  final accounts = accountsAsync.value!;
  final transactions = transactionsAsync.value!;

  final totalInitialBalance = accounts.fold<double>(
    0.0, (sum, account) => sum + account.initialBalance,
  );

  final totalTransactionValue = transactions.fold<double>(
    0.0, (sum, txn) {
      if (txn.type == 'income') {
        return sum + txn.amount;
      } else {
        return sum - txn.amount;
      }
    },
  );
  
  return totalInitialBalance + totalTransactionValue;
});

// Filtra transações para UMA conta específica (usando .family)
final accountTransactionsProvider =
    Provider.family<List<AppTransaction>, String>((ref, accountId) {
  final transactionsAsync = ref.watch(allTransactionsProvider);
  
  return transactionsAsync.maybeWhen(
    data: (transactions) => transactions
        .where((txn) => txn.accountId == accountId)
        .toList(),
    orElse: () => [],
  );
});

// Calcula o Saldo Específico de UMA conta
final accountSpecificBalanceProvider =
    Provider.family<double, String>((ref, accountId) {
  
  final accountsAsync = ref.watch(accountsProvider);
  final accountTransactions = ref.watch(accountTransactionsProvider(accountId));

  if (accountsAsync.isLoading) return 0.0;
  if (accountsAsync.hasError) return 0.0;

  final accounts = accountsAsync.value!;
  final Account? account;
  try {
    account = accounts.firstWhere((a) => a.id == accountId);
  } catch (e) {
    return 0.0; // Conta não encontrada
  }

  final initialBalance = account.initialBalance;

  final totalTransactionValue = accountTransactions.fold<double>(
    0.0, (sum, txn) {
      if (txn.type == 'income') {
        return sum + txn.amount;
      } else {
        return sum - txn.amount;
      }
    },
  );

  return initialBalance + totalTransactionValue;
});