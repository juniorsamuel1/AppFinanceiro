// Modelo de dados para a Projeção (Saldos Futuros)
class ProjectedBalance {
  final String id;
  final String userId;
  final DateTime date;
  final double balance;

  ProjectedBalance({
    required this.id,
    required this.userId,
    required this.date,
    required this.balance,
  });

  factory ProjectedBalance.fromMap(Map<String, dynamic> map) {
    return ProjectedBalance(
      id: map['id'] ?? '',
      userId: map['user_id'] ?? '',
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
    );
  }
}