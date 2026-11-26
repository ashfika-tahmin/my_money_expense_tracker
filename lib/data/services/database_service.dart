import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Manages the SQLite database connection and schema.
class DatabaseService {
  DatabaseService._internal();

  static final DatabaseService _instance = DatabaseService._internal();
  static DatabaseService get instance => _instance;

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'my_money.db');

    return openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        parent_id TEXT,
        icon_code_point INTEGER,
        color_value INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category_id TEXT NOT NULL,
        sub_category_id TEXT,
        date INTEGER NOT NULL,
        note TEXT,
        FOREIGN KEY (category_id) REFERENCES categories(id),
        FOREIGN KEY (sub_category_id) REFERENCES categories(id)
      )
    ''');

    await _createBudgetsTable(db);

    // Seed default categories
    await _seedDefaultCategories(db);
  }

  /// Adds newer tables to databases created by older app versions.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createBudgetsTable(db);
    }
  }

  /// One budget row per category per month.
  Future<void> _createBudgetsTable(Database db) async {
    await db.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        year INTEGER NOT NULL,
        month INTEGER NOT NULL,
        amount REAL NOT NULL,
        note TEXT,
        FOREIGN KEY (category_id) REFERENCES categories(id),
        UNIQUE(category_id, year, month)
      )
    ''');
  }

  Future<void> _seedDefaultCategories(Database db) async {
    final defaults = [
      // ── Expense top-level
      {
        'id': 'exp_house',
        'name': 'House Purpose',
        'type': 'expense',
        'parent_id': null,
        'icon_code_point': 0xe318, // home
        'color_value': 0xFFEF5350,
      },
      {
        'id': 'exp_office',
        'name': 'Office Purpose',
        'type': 'expense',
        'parent_id': null,
        'icon_code_point': 0xe0f7, // business_center
        'color_value': 0xFF42A5F5,
      },
      {
        'id': 'exp_other',
        'name': 'Others',
        'type': 'expense',
        'parent_id': null,
        'icon_code_point': 0xe57f, // more_horiz
        'color_value': 0xFFAB47BC,
      },
      // ── Expense sub-categories
      {
        'id': 'exp_house_rent',
        'name': 'House Rent',
        'type': 'expense',
        'parent_id': 'exp_house',
        'icon_code_point': 0xe318,
        'color_value': 0xFFEF5350,
      },
      {
        'id': 'exp_house_khala',
        'name': 'Khala (Food)',
        'type': 'expense',
        'parent_id': 'exp_house',
        'icon_code_point': 0xf0491, // restaurant
        'color_value': 0xFFEF5350,
      },
      {
        'id': 'exp_house_grocery',
        'name': 'Grocery',
        'type': 'expense',
        'parent_id': 'exp_house',
        'icon_code_point': 0xe2f9, // local_grocery_store
        'color_value': 0xFFEF5350,
      },
      {
        'id': 'exp_house_bills',
        'name': 'Bills & Utilities',
        'type': 'expense',
        'parent_id': 'exp_house',
        'icon_code_point': 0xe1b2, // flash_on
        'color_value': 0xFFEF5350,
      },
      {
        'id': 'exp_office_transport',
        'name': 'Transport',
        'type': 'expense',
        'parent_id': 'exp_office',
        'icon_code_point': 0xe531, // directions_bus
        'color_value': 0xFF42A5F5,
      },
      {
        'id': 'exp_office_lunch',
        'name': 'Office Lunch',
        'type': 'expense',
        'parent_id': 'exp_office',
        'icon_code_point': 0xe533, // lunch_dining
        'color_value': 0xFF42A5F5,
      },
      {
        'id': 'exp_office_stationery',
        'name': 'Stationery',
        'type': 'expense',
        'parent_id': 'exp_office',
        'icon_code_point': 0xe2a3, // edit
        'color_value': 0xFF42A5F5,
      },
      // ── Income top-level
      {
        'id': 'inc_salary',
        'name': 'Salary',
        'type': 'income',
        'parent_id': null,
        'icon_code_point': 0xe227, // account_balance_wallet
        'color_value': 0xFF66BB6A,
      },
      {
        'id': 'inc_business',
        'name': 'Business',
        'type': 'income',
        'parent_id': null,
        'icon_code_point': 0xe0af, // trending_up
        'color_value': 0xFF26A69A,
      },
      {
        'id': 'inc_other',
        'name': 'Other Income',
        'type': 'income',
        'parent_id': null,
        'icon_code_point': 0xe57f,
        'color_value': 0xFFFFA726,
      },
      // ── Income sub-categories
      {
        'id': 'inc_salary_basic',
        'name': 'Basic Salary',
        'type': 'income',
        'parent_id': 'inc_salary',
        'icon_code_point': 0xe227,
        'color_value': 0xFF66BB6A,
      },
      {
        'id': 'inc_salary_bonus',
        'name': 'Bonus',
        'type': 'income',
        'parent_id': 'inc_salary',
        'icon_code_point': 0xe8e5, // star
        'color_value': 0xFF66BB6A,
      },
      {
        'id': 'inc_business_freelance',
        'name': 'Freelance',
        'type': 'income',
        'parent_id': 'inc_business',
        'icon_code_point': 0xe7ef, // person_pin
        'color_value': 0xFF26A69A,
      },
      // ── Other top-level
      {
        'id': 'oth_transfer',
        'name': 'Transfer',
        'type': 'other',
        'parent_id': null,
        'icon_code_point': 0xe8d5, // swap_horiz
        'color_value': 0xFF78909C,
      },
      {
        'id': 'oth_saving',
        'name': 'Savings',
        'type': 'other',
        'parent_id': null,
        'icon_code_point': 0xe227,
        'color_value': 0xFF8D6E63,
      },
    ];

    final batch = db.batch();
    for (final cat in defaults) {
      batch.insert('categories', cat);
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
