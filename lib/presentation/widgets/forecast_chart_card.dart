import 'package:fl_chart/fl_chart.dart';
import 'package:finance_app/core/providers.dart';
import 'package:finance_app/domain/entities/projected_balance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class ForecastChartCard extends ConsumerWidget {
  final NumberFormat currencyFormat;
  const ForecastChartCard({super.key, required this.currencyFormat});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Observa o provider que roda a Edge Function e busca a previsão
    final forecastAsync = ref.watch(dailyForecastProvider);

    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Previsão de Saldo (30 dias)',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            // Tratamento de estados do FutureProvider
            forecastAsync.when(
              loading: () => const Center(
                child: SizedBox(
                  height: 200,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 10),
                      Text('Calculando previsão (Edge Function)...'),
                    ],
                  ),
                ),
              ),
              error: (err, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Erro ao carregar a previsão. Verifique a implantação da Edge Function: $err',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              ),
              data: (data) {
                if (data.isEmpty) {
                  return const Center(
                    child: SizedBox(
                      height: 200,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.bar_chart, size: 40, color: Colors.grey),
                          SizedBox(height: 10),
                          Text(
                            'Sem dados futuros. Adicione transações futuras ou recorrências para ver a projeção.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                
                return SizedBox(
                  height: 250,
                  width: double.infinity,
                  child: LineChart(
                    _buildChartData(data, currencyFormat),
                    // removemos 'swapAnimationDuration' e 'swapAnimationCurve' para compatibilidade
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Lógica de construção do gráfico
  LineChartData _buildChartData(
      List<ProjectedBalance> data, NumberFormat currencyFormat) {
    // 1. Encontrar valores min/max
    final minBalance = data.map((e) => e.balance).reduce((a, b) => a < b ? a : b);
    final maxBalance = data.map((e) => e.balance).reduce((a, b) => a > b ? a : b);
    
    // Adicionar margem para melhor visualização (10% do range)
    final range = maxBalance - minBalance;
    final buffer = range * 0.1;
    final chartMinY = (minBalance - buffer).floorToDouble();
    final chartMaxY = (maxBalance + buffer).ceilToDouble();

    // 2. Criar os pontos do gráfico (spots)
    // O eixo X é o índice do dia (0, 1, 2, ...)
    final List<FlSpot> spots = data.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.balance);
    }).toList();

    return LineChartData(
      // Títulos e Grid
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false, // Oculta linhas verticais para limpar o gráfico
        getDrawingHorizontalLine: (value) {
          return FlLine(
            color: Colors.grey.withOpacity(0.3),
            strokeWidth: 1,
          );
        },
      ),
      titlesData: FlTitlesData(
        show: true,
        // Eixos laterais/superiores: sem título (usando a sintaxe correta)
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        
        // Eixo Inferior (Datas)
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true, // Usa showTitles
            reservedSize: 30,
            interval: (data.length / 7).roundToDouble(), // Exibe a cada 7 dias
            getTitlesWidget: (value, meta) {
              // Converte o índice de volta para a data
              final index = value.toInt();
              if (index >= 0 && index < data.length) {
                final date = data[index].date;
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  space: 8.0,
                  child: Text(
                    DateFormat('dd/MM').format(date),
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                );
              }
              return const SizedBox();
            },
          ),
        ),
        
        // Eixo Esquerdo (Valores)
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true, // Usa showTitles
            reservedSize: 80, // Mais espaço para valores longos
            getTitlesWidget: (value, meta) {
              return Text(
                currencyFormat.format(value),
                style: const TextStyle(fontSize: 10, color: Colors.grey),
                textAlign: TextAlign.left,
              );
            },
          ),
        ),
      ),
      
      // Definição do Bordo e do Range
      borderData: FlBorderData(
        show: true,
        border: Border.all(color: Colors.grey.withOpacity(0.3), width: 1),
      ),
      minX: 0,
      maxX: (data.length - 1).toDouble(),
      minY: chartMinY,
      maxY: chartMaxY,
      
      // Linhas (Lines)
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: Colors.deepPurple,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: false, // Não mostra pontos individuais
            checkToShowDot: (spot, barData) {
              // Mostra o ponto apenas no último dia (previsão final)
              return spot.x == barData.spots.last.x;
            },
          ),
          belowBarData: BarAreaData(
            show: true,
            color: Colors.deepPurple.withOpacity(0.2), // Área colorida abaixo da linha
          ),
        ),
      ],
    );
  }
}