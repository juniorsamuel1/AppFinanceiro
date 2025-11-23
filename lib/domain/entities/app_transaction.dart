// Modelo de dados para 'Transaction'
class AppTransaction {
  final String id;
  final String userId;
  final String accountId;
  final String? categoryId;
  final String type; // 'income' ou 'expense'
  final String title;
  final double amount; // Sempre positivo
  final DateTime date;
  
  // --- CAMPOS DE RECORRÊNCIA ---
  final bool isRecurring;
  final Map<String, dynamic>? recurrenceRule; // Ex: { "freq": "monthly", "interval": 1 }

  AppTransaction({
    required this.id,
    required this.userId,
    required this.accountId,
    this.categoryId,
    required this.type,
    required this.title,
    required this.amount,
    required this.date,
    this.isRecurring = false, // Padrão
    this.recurrenceRule,
  });

  // Factory constructor atualizado com proteção contra NULOS
  factory AppTransaction.fromMap(Map<String, dynamic> map) {
    return AppTransaction(
      id: map['id'] ?? '',
      userId: map['user_id'] ?? '',
      accountId: map['account_id'] ?? '',
      categoryId: map['category_id'],
      type: map['type'] ?? 'expense',
      title: map['title'] ?? 'Sem Título',
      // CORREÇÃO CRÍTICA: Trata nulos com segurança (usa 0.0 se vier null)
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      
      // Novos campos
      isRecurring: map['is_recurring'] ?? false,
      recurrenceRule: map['recurrence_rule'] as Map<String, dynamic>?,
    );
  }
}