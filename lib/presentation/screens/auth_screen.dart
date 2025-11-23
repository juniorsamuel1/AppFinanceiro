import 'package:finance_app/core/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _signIn() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(supabaseProvider).auth.signInWithPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );
    } on AuthException catch (e) {
      // DEBUG: Imprime o erro completo no console
      print('--- ERRO DETALHADO (SignIn) ---');
      print(e);
      print('---------------------------------');
      
      setState(() {
        _errorMessage = e.message; // Mantemos a mensagem original por enquanto
      });
    } catch (e) {
      // DEBUG: Imprime o erro completo no console
      print('--- ERRO DETALHADO (SignIn Catch-All) ---');
      print(e);
      print('---------------------------------');
      
      setState(() {
        _errorMessage = 'Ocorreu um erro inesperado. Verifique o console.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _signUp() async {
    // 1. Ativa o 'loading' e limpa erros anteriores
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      // 2. Chama a função de cadastro do Supabase
      // Como desativamos a "confirmação de e-mail" no painel,
      // isso irá criar o usuário E logar automaticamente.
      await ref.read(supabaseProvider).auth.signUp(
            email: email,
            password: password,
          );
      
      // 3. Sucesso!
      // Não precisamos fazer nada aqui. O GoRouter (no router.dart)
      // vai detectar a mudança no 'authStreamProvider' e
      // vai nos redirecionar para a '/home' automaticamente.

    } on AuthException catch (e) {
      // 4. Erro de autenticação
      // DEBUG: Imprime o erro completo no console
      print('--- ERRO DETALHADO (SignUp) ---');
      print(e);
      print('---------------------------------');
      
      setState(() {
        _errorMessage = e.message; // Mantemos a mensagem original
      });
    } catch (e) {
      // 5. Erro genérico
      // DEBUG: Imprime o erro completo no console
      print('--- ERRO DETALHADO (SignUp Catch-All) ---');
      print(e);
      print('---------------------------------');
      
      setState(() {
        _errorMessage = 'Ocorreu um erro inesperado. Verifique o console.';
      });
    } finally {
      // 6. Desativa o 'loading'
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Definindo o padding do Card (similar a mb-6, py-6 do Vuexy)
    const cardPadding = 30.0; 
    
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420), // Levemente mais largo
          child: Card(
            // Card Theme já configura elevation e shape
            child: Padding(
              padding: const EdgeInsets.all(cardPadding),
              child: SingleChildScrollView( // Garante que o layout se ajuste em telas menores
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- VUEXY LOGO (Simulado) ---
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.savings_outlined, color: Theme.of(context).colorScheme.primary, size: 32),
                        const SizedBox(width: 8),
                        Text(
                          'Financeiro',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32), // Espaçamento mb-6
                    
                    // --- TÍTULOS DE BEM-VINDO ---
                    Text(
                      'Bem-vindo(a) ao Financeiro! 👋', // Adaptado de "Welcome to Vuexy! 👋"
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                      textAlign: TextAlign.left,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Faça login na sua conta e comece a aventura', // Adaptado de "Please sign-in..."
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
                      textAlign: TextAlign.left,
                    ),
                    const SizedBox(height: 32), // Espaçamento mb-6

                    // --- FORMULÁRIO ---
                    TextField(
                      controller: _emailController,
                      decoration: const InputDecoration(labelText: 'Email ou Usuário'), // Adaptado de "Email or Username"
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      decoration: const InputDecoration(labelText: 'Senha'),
                      obscureText: true,
                    ),
                    const SizedBox(height: 32),
                    
                    if (_errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    
                    // --- BOTÃO LOGIN ---
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            onPressed: _signIn,
                            style: ElevatedButton.styleFrom(
                              // Padding vertical para fazer o botão parecer maior (mb-6 do Vuexy)
                              padding: const EdgeInsets.symmetric(vertical: 14), 
                            ),
                            child: const Text('Entrar'),
                          ),
                    
                    const SizedBox(height: 16), // Espaçamento mb-4

                    // --- LINK DE CADASTRO ---
                    Center(
                      child: TextButton(
                        onPressed: _signUp,
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.primary,
                        ),
                        child: Text(
                          'Não tem uma conta? Cadastre-se',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),

                    // --- DIVIDER (Simulado) ---
                    const Row(
                      children: [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10.0),
                          child: Text('ou', style: TextStyle(color: Colors.grey)),
                        ),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // --- BOTÕES DE MÍDIA SOCIAL (Exemplo) ---
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.facebook, size: 24),
                          onPressed: () {},
                          color: Colors.blue.shade800,
                        ),
                        IconButton(
                          icon: const Icon(Icons.g_mobiledata, size: 28),
                          onPressed: () {},
                          color: Colors.red,
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}