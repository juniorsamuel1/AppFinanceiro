import 'package:finance_app/core/providers.dart';
import 'package:finance_app/domain/entities/category.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Interface para o Repositório de Categorias
abstract class ICategoryRepository {
  Future<List<Category>> getCategories();
  Future<List<CategoryGroup>> getCategoryGroups();
}

// Implementação que busca Grupos e Espécies no Supabase
class CategoryRepository implements ICategoryRepository {
  final SupabaseClient _client;

  CategoryRepository(this._client);

  @override
  Future<List<Category>> getCategories() async {
    try {
      // Busca as Espécies (Subcategorias)
      final response =
          await _client.from('categories').select().order('name', ascending: true);
      return response.map((data) => Category.fromMap(data)).toList();
    } catch (e) {
      print('Erro ao buscar categorias (espécies): $e');
      return [];
    }
  }
  
  @override
  Future<List<CategoryGroup>> getCategoryGroups() async {
    try {
      // Busca os Gêneros (Macrogrupos)
      final response =
          await _client.from('category_groups').select().order('name', ascending: true);
      return response.map((data) => CategoryGroup.fromMap(data)).toList();
    } catch (e) {
      print('Erro ao buscar grupos de categoria (gêneros): $e');
      return [];
    }
  }
}