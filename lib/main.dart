import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finance_app/core/router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; 

// --- Configuração do Supabase ---
// TODO: Substitua pelas suas chaves do Supabase
const String supabaseUrl = 'https://csncmdpmoijrasgcmjeg.supabase.co';
const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImNzbmNtZHBtb2lqcmFzZ2NtamVnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMyOTQzNzgsImV4cCI6MjA3ODg3MDM3OH0.CllFoHX0QfqTBU_23Fs96stgvD8KaxZth6H5pfecPtY';

// --- COR DO VUEXY PRIMARY: #7367F0 ---
const MaterialColor vuexyPrimary = MaterialColor(
  0xFF7367F0, // O valor principal da cor
  <int, Color>{
    50: Color(0xFFEFEFFE),
    100: Color(0xFFCFCBFE),
    200: Color(0xFFAFA7FE),
    300: Color(0xFF8E88FD),
    400: Color(0xFF7367F0), 
    500: Color(0xFF7367F0), // O valor principal deve estar no índice 500
    600: Color(0xFF5746E3),
    700: Color(0xFF4C3EC3),
    800: Color(0xFF4136A4),
    900: Color(0xFF362E84),
  },
);

// --- DEFINIÇÃO DO CARD THEME (Para ser usado na atribuição) ---
const vuexyCardTheme = CardTheme( // Usando o construtor CardTheme
  elevation: 0, // Cards planos, estilo Vuexy
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(10)),
  ),
);
// -----------------------------------------------------------


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa o Supabase
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Observa o provedor do roteador
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Gestor Financeiro',
      // Adicionando localizations delegates (necessário para i18n/DatePicker)
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('pt', 'BR'), 
      ],
      // --- TEMA VUEXY ---
      theme: ThemeData(
        fontFamily: 'Public Sans', 
        primarySwatch: vuexyPrimary, 
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F7FA), 
        colorScheme: ColorScheme.fromSeed(
          seedColor: vuexyPrimary, 
          brightness: Brightness.light,
          primary: vuexyPrimary, 
        ),
        // Estilo dos campos de input (Vuexy: arredondado, fundo branco, borda cinza)
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white, 
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)), 
            borderSide: BorderSide(color: Color(0xFFE4E6EB)), 
          ),
          enabledBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            borderSide: BorderSide(color: Color(0xFFE4E6EB)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: const BorderRadius.all(Radius.circular(8)),
            borderSide: BorderSide(color: vuexyPrimary.shade400, width: 2), 
          ),
          labelStyle: TextStyle(color: Colors.grey.shade600),
          hintStyle: TextStyle(color: Colors.grey.shade400),
        ),
        // --- CORREÇÃO FINAL DE TIPO: Usamos o CAST para resolver a incompatibilidade ---
        cardTheme: vuexyCardTheme as CardThemeData, 
        // ------------------------------------------
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 40),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8), 
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
        ),
      ),
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}