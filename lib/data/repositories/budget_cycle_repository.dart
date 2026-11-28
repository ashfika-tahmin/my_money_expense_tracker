import 'package:uuid/uuid.dart';

import '../../domain/models/budget_cycle.dart';
import '../services/database_service.dart';

/// Repository for CRUD operations on [BudgetCycle] entities.
class BudgetCycleRepository {
  BudgetCycleRepository({DatabaseService? dbService})
      : _dbService = dbService ?? DatabaseService.instance;

  final DatabaseService _dbService;

  Future<List<BudgetCycle>> getAllCycles() async {
    final db = await _dbService.database;
    final maps = await db.query(
      'budget_cycles',
      orderBy: 'start_date DESC',
    );
    return maps.map(BudgetCycle.fromMap).toList();
  }

  /// Returns the single open (active) cycle, or null if none exists.
  Future<BudgetCycle?> getActiveCycle() async {
    final db = await _dbService.database;
    final maps = await db.query(
      'budget_cycles',
      where: 'is_active = 1',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return BudgetCycle.fromMap(maps.first);
  }

  Future<BudgetCycle?> getCycleById(String id) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'budget_cycles',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return BudgetCycle.fromMap(maps.first);
  }

  Future<void> insertCycle(BudgetCycle cycle) async {
    final db = await _dbService.database;
    await db.insert('budget_cycles', cycle.toMap());
  }

  Future<void> updateCycle(BudgetCycle cycle) async {
    final db = await _dbService.database;
    await db.update(
      'budget_cycles',
      cycle.toMap(),
      where: 'id = ?',
      whereArgs: [cycle.id],
    );
  }

  /// Closes the cycle identified by [id]:
  /// sets its end_date to [endDate] and marks is_active = 0.
  Future<void> closeCycle(String id, DateTime endDate) async {
    final db = await _dbService.database;
    await db.update(
      'budget_cycles',
      {
        'end_date': endDate.millisecondsSinceEpoch,
        'is_active': 0,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Clears the is_active flag on all rows (call before inserting a new one).
  Future<void> deactivateAll() async {
    final db = await _dbService.database;
    await db.update('budget_cycles', {'is_active': 0});
  }

  Future<void> deleteCycle(String id) async {
    final db = await _dbService.database;
    await db.delete('budget_cycles', where: 'id = ?', whereArgs: [id]);
  }

  /// Creates and persists a fresh open cycle, closing [previousId] first.
  /// Returns the new cycle's id.
  Future<String> openNewCycle({
    required CycleMode mode,
    required DateTime startDate,
    String? previousId,
    DateTime? previousEndDate,
  }) async {
    final db = await _dbService.database;
    await db.transaction((txn) async {
      // 1. Close the previous cycle if supplied.
      if (previousId != null && previousEndDate != null) {
        await txn.update(
          'budget_cycles',
          {
            'end_date': previousEndDate.millisecondsSinceEpoch,
            'is_active': 0,
          },
          where: 'id = ?',
          whereArgs: [previousId],
        );
      } else {
        // Deactivate any stray active rows.
        await txn.update('budget_cycles', {'is_active': 0});
      }

      // 2. Insert the new cycle.
      final id = const Uuid().v4();
      await txn.insert('budget_cycles', {
        'id': id,
        'mode': mode.name,
        'start_date': startDate.millisecondsSinceEpoch,
        'end_date': null,
        'fixed_start_day': null,
        'is_active': 1,
      });
      return id;
    });

    // Return the id of the newly inserted cycle.
    final active = await getActiveCycle();
    return active!.id;
  }
}
