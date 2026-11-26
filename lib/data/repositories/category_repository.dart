import '../../domain/models/category.dart';
import '../services/database_service.dart';

/// Repository for CRUD operations on [Category] entities.
class CategoryRepository {
  CategoryRepository({DatabaseService? dbService})
      : _dbService = dbService ?? DatabaseService.instance;

  final DatabaseService _dbService;

  Future<List<Category>> getAllCategories() async {
    final db = await _dbService.database;
    final maps = await db.query('categories', orderBy: 'name ASC');
    return maps.map(Category.fromMap).toList();
  }

  Future<List<Category>> getCategoriesByType(TransactionType type) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'categories',
      where: 'type = ? AND parent_id IS NULL',
      whereArgs: [type.name],
      orderBy: 'name ASC',
    );
    return maps.map(Category.fromMap).toList();
  }

  Future<List<Category>> getSubCategories(String parentId) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'categories',
      where: 'parent_id = ?',
      whereArgs: [parentId],
      orderBy: 'name ASC',
    );
    return maps.map(Category.fromMap).toList();
  }

  Future<Category?> getCategoryById(String id) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Category.fromMap(maps.first);
  }

  Future<void> insertCategory(Category category) async {
    final db = await _dbService.database;
    await db.insert('categories', category.toMap());
  }

  Future<void> updateCategory(Category category) async {
    final db = await _dbService.database;
    await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<void> deleteCategory(String id) async {
    final db = await _dbService.database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
