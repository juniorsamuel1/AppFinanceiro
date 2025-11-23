// Modelo de dados para 'Account'
class Account {
  final String id;
  final String userId;
  final String name;
  final String type;
  final double initialBalance;
  final String currency;
  final DateTime createdAt;

  Account({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    required this.initialBalance,
    required this.currency,
    required this.createdAt,
  });

  // Factory constructor atualizado com proteção contra NULOS
  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['id'] ?? '',
      userId: map['user_id'] ?? '',
      name: map['name'] ?? 'Conta Sem Nome',
      type: map['type'] ?? 'checking',
      // CORREÇÃO CRÍTICA: Trata nulos com segurança (usa 0.0 se vier null)
      initialBalance: (map['initial_balance'] as num?)?.toDouble() ?? 0.0,
      currency: map['currency'] ?? 'BRL',
      createdAt: DateTime.tryParse(map['created_at'] ?? '') ?? DateTime.now(),
    );
  }
}