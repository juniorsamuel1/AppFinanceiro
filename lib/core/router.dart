import 'package:finance_app/core/providers.dart';
import 'package:finance_app/presentation/screens/account_detail_screen.dart'; // <-- NOVO IMPORT
import 'package:finance_app/presentation/screens/auth_screen.dart';
import 'package:finance_app/presentation/screens/home_screen.dart';
import 'package:finance_app/presentation/screens/splash_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// Provedor do GoRouter
final routerProvider = Provider<GoRouter>((ref) {
  // Observa o stream de autenticação
  final authState = ref.watch(authStreamProvider);

  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
        routes: [
          // Rota Aninhada: /home/account/UUID_DA_CONTA
          GoRoute(
            path: 'account/:id', // :id é o parâmetro
            builder: (context, state) {
              final accountId = state.pathParameters['id']!;
              return AccountDetailScreen(accountId: accountId);
            },
          ),
        ],
      ),
    ],
    redirect: (context, state) {
      final authStatus = authState.value;
      final isAuthenticating =
          state.matchedLocation == '/login' || state.matchedLocation == '/splash';

      // 1. Estado de carregamento
      if (authStatus == null) {
        return '/splash';
      }

      // 2. Usuário logado
      if (authStatus.session != null) {
        return isAuthenticating ? '/home' : null;
      }
      
      // 3. Usuário não logado
      else {
        return state.matchedLocation == '/login' ? null : '/login';
      }
    },
  );
});