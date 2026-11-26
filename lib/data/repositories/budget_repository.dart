import '../../domain/models/budget.dart';
import '../services/database_service.dart';

/// Repository for CRUD operations on [Budget] entities.
class BudgetRepository {
  BudgetRepository({DatabaseService? dbService})
      : _dbService = dbService ?? DatabaseService.instance;

  final DatabaseService _dbService;

  Future<List<Budget>> getAllBudgets() async {
    final db = await _dbService.database;
    final maps = await db.query(
      'budgets',
      orderBy: 'year DESC, month DESC, amount DESC',
    );
    return maps.map(Budget.fromMap).toList();
  }

  Future<List<Budget>> getBudgetsByMonth(DateTime month) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'budgets',
      where: 'year = ? AND month = ?',
      whereArgs: [month.year, month.month],
      orderBy: 'amount DESC',
    );
    return maps.map(Budget.fromMap).toList();
  }

  Future<Budget?> getBudgetForCategoryMonth(
    String categoryId,
    DateTime month,
  ) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'budgets',
      where: 'category_id = ? AND year = ? AND month = ?',
      whereArgs: [categoryId, month.year, month.month],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Budget.fromMap(maps.first);
  }

  Future<void> insertBudget(Budget budget) async {
    final db = await _dbService.database;
    await db.insert('budgets', budget.toMap());
  }

  Future<void> updateBudget(Budget budget) async {
    final db = await _dbService.database;
    await db.update(
      'budgets',
      budget.toMap(),
      where: 'id = ?',
      whereArgs: [budget.id],
    );
  }

  Future<void> deleteBudget(String id) async {
    final db = await _dbService.database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }
}
