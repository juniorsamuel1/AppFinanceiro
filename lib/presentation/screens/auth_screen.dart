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
    // Validação básica antes de enviar
    if (_emailController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, preencha email e senha.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await ref.read(supabaseProvider).auth.signInWithPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );
      
      // Verifica se o login foi bem-sucedido
      if (response.user == null) {
        throw AuthException('Login falhou - usuário não encontrado');
      }
      
    } on AuthException catch (e) {
      print('--- ERRO DETALHADO (SignIn) ---');
      print('Mensagem: ${e.message}');
      print('Código: ${e.statusCode}');
      print('---------------------------------');
      
      setState(() {
        // Traduz mensagens de erro comuns
        if (e.message.contains('Invalid login credentials')) {
          _errorMessage = 'Email ou senha incorretos.';
        } else if (e.message.contains('Email not confirmed')) {
          _errorMessage = 'Por favor, confirme seu email antes de fazer login.';
        } else {
          _errorMessage = 'Erro ao fazer login: ${e.message}';
        }
      });
    } catch (e) {
      print('--- ERRO DETALHADO (SignIn Catch-All) ---');
      print(e);
      print('---------------------------------');
      
      setState(() {
        _errorMessage = 'Ocorreu um erro inesperado. Tente novamente.';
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
    // Validação básica antes de enviar
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    
    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, preencha email e senha.';
      });
      return;
    }
    
    // Validação de email
    if (!email.contains('@') || !email.contains('.')) {
      setState(() {
        _errorMessage = 'Por favor, insira um email válido.';
      });
      return;
    }
    
    // Validação de senha (mínimo 6 caracteres - padrão do Supabase)
    if (password.length < 6) {
      setState(() {
        _errorMessage = 'A senha deve ter no mínimo 6 caracteres.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // CORREÇÃO CRÍTICA: Agora usando os parâmetros corretos
      final response = await ref.read(supabaseProvider).auth.signUp(
            email: email,
            password: password,
            // Opcional: adicionar metadata do usuário
            data: {
              'display_name': email.split('@')[0], // Nome de exibição padrão
            },
          );
      
      print('--- CADASTRO BEM-SUCEDIDO ---');
      print('User ID: ${response.user?.id}');
      print('Email: ${response.user?.email}');
      print('Session: ${response.session != null ? "Criada" : "Aguardando confirmação"}');
      print('-----------------------------');
      
      // Verifica se precisa confirmar email
      if (response.session == null) {
        // Se a confirmação de email está habilitada
        setState(() {
          _errorMessage = null;
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cadastro realizado! Verifique seu email para confirmar a conta.'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 5),
            ),
          );
        }
      } else {
        // Se a confirmação de email está desabilitada, o usuário já está logado
        print('Usuário logado automaticamente após cadastro.');
      }
      
    } on AuthException catch (e) {
      print('--- ERRO DETALHADO (SignUp) ---');
      print('Mensagem: ${e.message}');
      print('Código: ${e.statusCode}');
      print('---------------------------------');
      
      setState(() {
        // Traduz mensagens de erro comuns
        if (e.message.contains('User already registered')) {
          _errorMessage = 'Este email já está cadastrado. Faça login.';
        } else if (e.message.contains('anonymous_provider_disabled')) {
          _errorMessage = 'Erro de configuração. Verifique as configurações de autenticação no Supabase.';
        } else if (e.message.contains('Password should be at least')) {
          _errorMessage = 'A senha deve ter no mínimo 6 caracteres.';
        } else {
          _errorMessage = 'Erro ao criar conta: ${e.message}';
        }
      });
    } catch (e) {
      print('--- ERRO DETALHADO (SignUp Catch-All) ---');
      print(e);
      print('---------------------------------');
      
      setState(() {
        _errorMessage = 'Ocorreu um erro inesperado. Tente novamente.';
      });
    } finally {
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
    const cardPadding = 30.0; 
    
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(cardPadding),
              child: SingleChildScrollView(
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
                    const SizedBox(height: 32),
                    
                    // --- TÍTULOS DE BEM-VINDO ---
                    Text(
                      'Bem-vindo(a) ao Financeiro! 👋',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                      textAlign: TextAlign.left,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Faça login na sua conta e comece a aventura',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
                      textAlign: TextAlign.left,
                    ),
                    const SizedBox(height: 32),

                    // --- FORMULÁRIO ---
                    TextField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        hintText: 'seu@email.com',
                      ),
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      enableSuggestions: false,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      decoration: const InputDecoration(
                        labelText: 'Senha',
                        hintText: 'Digite sua senha',
                      ),
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                    ),
                    const SizedBox(height: 32),
                    
                    if (_errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    
                    // --- BOTÃO LOGIN ---
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            onPressed: _signIn,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14), 
                            ),
                            child: const Text('Entrar'),
                          ),
                    
                    const SizedBox(height: 16),

                    // --- LINK DE CADASTRO ---
                    Center(
                      child: TextButton(
                        onPressed: _isLoading ? null : _signUp,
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
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Login com Facebook em desenvolvimento')),
                            );
                          },
                          color: Colors.blue.shade800,
                        ),
                        IconButton(
                          icon: const Icon(Icons.g_mobiledata, size: 28),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Login com Google em desenvolvimento')),
                            );
                          },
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