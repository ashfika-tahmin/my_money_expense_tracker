import 'package:sqflite/sqflite.dart';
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

  /// Returns all budgets linked to [cycleId].
  Future<List<Budget>> getBudgetsByCycleId(String cycleId) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'budgets',
      where: 'cycle_id = ?',
      whereArgs: [cycleId],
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

  /// Returns the budget for [categoryId] in [cycleId], or null.
  Future<Budget?> getBudgetForCategoryCycle(
    String categoryId,
    String cycleId,
  ) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'budgets',
      where: 'category_id = ? AND cycle_id = ?',
      whereArgs: [categoryId, cycleId],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Budget.fromMap(maps.first);
  }

  Future<void> insertBudget(Budget budget) async {
    final db = await _dbService.database;
    await db.insert(
      'budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateBudget(Budget budget) async {
    final db = await _dbService.database;
    await db.update(
      'budgets',
      budget.toMap(),
      where: 'id = ?',
      whereArgs: [budget.id],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteBudget(String id) async {
    final db = await _dbService.database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }
}
