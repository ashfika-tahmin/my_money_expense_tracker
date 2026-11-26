import '../../domain/models/category.dart';
import '../../domain/models/transaction.dart';
import '../services/database_service.dart';

/// Repository for CRUD operations on [Transaction] entities.
class TransactionRepository {
  TransactionRepository({DatabaseService? dbService})
      : _dbService = dbService ?? DatabaseService.instance;

  final DatabaseService _dbService;

  Future<List<Transaction>> getAllTransactions() async {
    final db = await _dbService.database;
    final maps = await db.query('transactions', orderBy: 'date DESC');
    return maps.map(Transaction.fromMap).toList();
  }

  Future<List<Transaction>> getTransactionsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'transactions',
      where: 'date >= ? AND date <= ?',
      whereArgs: [
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
      orderBy: 'date DESC',
    );
    return maps.map(Transaction.fromMap).toList();
  }

  Future<List<Transaction>> getTransactionsByType(
    TransactionType type,
  ) async {
    final db = await _dbService.database;
    final maps = await db.query(
      'transactions',
      where: 'type = ?',
      whereArgs: [type.name],
      orderBy: 'date DESC',
    );
    return maps.map(Transaction.fromMap).toList();
  }

  /// One page of transactions for the export pipeline.
  ///
  /// [startInclusive] / [endInclusive] are epoch-millisecond bounds (the
  /// caller expands the end date to 23:59:59.999 so the whole day is kept).
  /// Paging with `limit`/`offset` keeps memory bounded on large histories.
  Future<List<Transaction>> getTransactionsBatched({
    DateTime? startInclusive,
    DateTime? endInclusive,
    int limit = 1000,
    int offset = 0,
  }) async {
    final db = await _dbService.database;
    final where = <String>[];
    final args = <Object?>[];

    if (startInclusive != null) {
      where.add('date >= ?');
      args.add(startInclusive.millisecondsSinceEpoch);
    }
    if (endInclusive != null) {
      where.add('date <= ?');
      args.add(endInclusive.millisecondsSinceEpoch);
    }

    final maps = await db.query(
      'transactions',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'date DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map(Transaction.fromMap).toList();
  }

  Future<Map<String, double>> getTotals() async {
    final db = await _dbService.database;
    final result = await db.rawQuery('''
      SELECT type, SUM(amount) as total
      FROM transactions
      GROUP BY type
    ''');

    final totals = <String, double>{
      'income': 0.0,
      'expense': 0.0,
      'other': 0.0,
    };

    for (final row in result) {
      final type = row['type'] as String;
      final total = (row['total'] as num?)?.toDouble() ?? 0.0;
      totals[type] = total;
    }

    return totals;
  }

  Future<void> insertTransaction(Transaction transaction) async {
    final db = await _dbService.database;
    await db.insert('transactions', transaction.toMap());
  }

  Future<void> updateTransaction(Transaction transaction) async {
    final db = await _dbService.database;
    await db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<void> deleteTransaction(String id) async {
    final db = await _dbService.database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }
}
