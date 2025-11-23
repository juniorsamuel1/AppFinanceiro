import 'package:finance_app/core/providers.dart';
import 'package:finance_app/domain/entities/projected_balance.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class IForecastRepository {
  Future<List<ProjectedBalance>> getDailyForecast(int horizonDays);
  Future<void> runForecastEngine(int horizonDays);
}

class ForecastRepository implements IForecastRepository {
  final SupabaseClient _client;

  ForecastRepository(this._client);

  // 1. Roda a Edge Function para materializar os dados
  @override
  Future<void> runForecastEngine(int horizonDays) async {
    final today = DateTime.now().toIso8601String().split('T')[0];
    try {
      // Chama a Edge Function para computar e salvar a projeção no DB
      final response = await _client.functions.invoke(
        'forecast-compute-daily',
        method: HttpMethod.get,
        headers: {'Content-Type': 'application/json'},
        // CORREÇÃO CRÍTICA: 'query' mudou para 'queryParameters'
        queryParameters: {
          'start': today,
          'horizon': horizonDays.toString(),
        },
      );
      
      if (response.status != 200) {
        throw Exception('Erro ao rodar o motor de previsão: ${response.data}');
      }
      
    } catch (e) {
      print('Erro no runForecastEngine: $e');
      throw Exception('Falha na comunicação com o motor de previsão.');
    }
  }

  // 2. Busca os dados materializados no banco
  @override
  Future<List<ProjectedBalance>> getDailyForecast(int horizonDays) async {
    final today = DateTime.now().toIso8601String().split('T')[0];
    final endDate = DateTime.now().add(Duration(days: horizonDays)).toIso8601String().split('T')[0];

    try {
      // Busca os dados diretamente da tabela future_balances (dados materializados)
      final response = await _client
          .from('future_balances')
          .select()
          .gte('date', today) // Maior ou igual a hoje
          .lte('date', endDate) // Menor ou igual ao fim do horizonte
          .order('date', ascending: true);

      return response.map((data) => ProjectedBalance.fromMap(data)).toList();
      
    } catch (e) {
      print('Erro ao buscar previsão: $e');
      return [];
    }
  }
}