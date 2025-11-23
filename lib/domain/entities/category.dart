// Modelo de dados para 'CategoryGroup' (Gênero/Macrogrupo)
class CategoryGroup {
  final String id;
  final String name;
  final String type; // 'income' ou 'expense'

  CategoryGroup({required this.id, required this.name, required this.type});

  factory CategoryGroup.fromMap(Map<String, dynamic> map) {
    return CategoryGroup(
      id: map['id'] ?? '',
      name: map['name'] ?? 'Grupo Sem Nome',
      type: map['type'] ?? 'expense',
    );
  }

  @override
  String toString() => name;
}

// Modelo de dados para 'Category' (Espécie/Subcategoria)
class Category {
  final String id;
  final String? userId; // Nulo para categorias globais
  final String name;
  final String groupId; // FK para CategoryGroup
  final String? icon;
  final String? color;
  // NOTE: O 'type' não está mais aqui; ele vem do Group

  Category({
    required this.id,
    this.userId,
    required this.name,
    required this.groupId,
    this.icon,
    this.color,
  });

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] ?? '',
      userId: map['user_id'],
      name: map['name'] ?? 'Sem Categoria',
      groupId: map['group_id'] ?? '',
      icon: map['icon'],
      color: map['color'],
    );
  }

  @override
  String toString() => name;
}