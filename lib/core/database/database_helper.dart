import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:maalem/core/services/backup_service.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'maalem.db');
    return await openDatabase(
      path,
      version: 4,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onOpen: (db) async {
        // Always ensure the dummy workshop exists to prevent FK errors
        await db.insert('workshops', {
          'id': 'none',
          'title': 'بدون ورشة',
          'location': '',
          'status': 'active',
          'created_at': DateTime.now().toIso8601String()
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      },
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE attendance ADD COLUMN work_type TEXT NOT NULL DEFAULT "daily"');
      await db.execute('ALTER TABLE attendance ADD COLUMN custom_wage REAL');
    }
    if (oldVersion < 3) {
      // Create a dummy workshop with ID 'none' to satisfy the Foreign Key constraint for global tracking
      await db.insert('workshops', {
        'id': 'none',
        'title': 'بدون ورشة',
        'location': '',
        'status': 'active',
        'created_at': DateTime.now().toIso8601String()
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    if (oldVersion < 4) {
      // Add indexing for performance on reports
      await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_date_workshop ON attendance (date, workshop_id)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_advances_date_workshop ON advances (date, workshop_id)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_expenses_date_workshop ON expenses (date, workshop_id)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_payments_date_workshop ON client_payments (date, workshop_id)');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Workers table
    await db.execute('''
      CREATE TABLE workers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT,
        rank TEXT NOT NULL DEFAULT 'khaddam',
        default_wage REAL NOT NULL DEFAULT 100,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Workshops (Chantiers) table
    await db.execute('''
      CREATE TABLE workshops (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        location TEXT,
        status TEXT NOT NULL DEFAULT 'active',
        created_at TEXT NOT NULL
      )
    ''');
    
    // Insert dummy workshop for global tracking
    await db.insert('workshops', {
      'id': 'none',
      'title': 'بدون ورشة',
      'location': '',
      'status': 'active',
      'created_at': DateTime.now().toIso8601String()
    });

    // Worker-Workshop junction table
    await db.execute('''
      CREATE TABLE worker_workshop (
        id TEXT PRIMARY KEY,
        worker_id TEXT NOT NULL,
        workshop_id TEXT NOT NULL,
        FOREIGN KEY (worker_id) REFERENCES workers(id) ON DELETE CASCADE,
        FOREIGN KEY (workshop_id) REFERENCES workshops(id) ON DELETE CASCADE,
        UNIQUE(worker_id, workshop_id)
      )
    ''');

    // Attendance table
    await db.execute('''
      CREATE TABLE attendance (
        id TEXT PRIMARY KEY,
        worker_id TEXT NOT NULL,
        workshop_id TEXT NOT NULL,
        date TEXT NOT NULL,
        status REAL NOT NULL DEFAULT 1.0,
        work_type TEXT NOT NULL DEFAULT 'daily',
        custom_wage REAL,
        FOREIGN KEY (worker_id) REFERENCES workers(id) ON DELETE CASCADE,
        FOREIGN KEY (workshop_id) REFERENCES workshops(id) ON DELETE CASCADE
      )
    ''');

    // Advances table
    await db.execute('''
      CREATE TABLE advances (
        id TEXT PRIMARY KEY,
        worker_id TEXT NOT NULL,
        workshop_id TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        FOREIGN KEY (worker_id) REFERENCES workers(id) ON DELETE CASCADE,
        FOREIGN KEY (workshop_id) REFERENCES workshops(id) ON DELETE CASCADE
      )
    ''');

    // Expenses table
    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        workshop_id TEXT NOT NULL,
        item_name TEXT NOT NULL,
        quantity REAL NOT NULL DEFAULT 1,
        price REAL NOT NULL,
        date TEXT NOT NULL,
        FOREIGN KEY (workshop_id) REFERENCES workshops(id) ON DELETE CASCADE
      )
    ''');

    // Client payments table
    await db.execute('''
      CREATE TABLE client_payments (
        id TEXT PRIMARY KEY,
        workshop_id TEXT NOT NULL,
        amount_received REAL NOT NULL,
        date TEXT NOT NULL,
        FOREIGN KEY (workshop_id) REFERENCES workshops(id) ON DELETE CASCADE
      )
    ''');

    // Tasks table
    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        workshop_id TEXT NOT NULL,
        description TEXT NOT NULL,
        due_date TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (workshop_id) REFERENCES workshops(id) ON DELETE CASCADE
      )
    ''');

    // Settlements tracking
    await db.execute('''
      CREATE TABLE settlements (
        id TEXT PRIMARY KEY,
        worker_id TEXT NOT NULL,
        workshop_id TEXT NOT NULL,
        settlement_date TEXT NOT NULL,
        total_wage REAL NOT NULL,
        total_advances REAL NOT NULL,
        net_amount REAL NOT NULL,
        FOREIGN KEY (worker_id) REFERENCES workers(id) ON DELETE CASCADE,
        FOREIGN KEY (workshop_id) REFERENCES workshops(id) ON DELETE CASCADE
      )
    ''');

    // Create indexes for performance
    await db.execute('CREATE INDEX IF NOT EXISTS idx_attendance_date_workshop ON attendance (date, workshop_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_advances_date_workshop ON advances (date, workshop_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_expenses_date_workshop ON expenses (date, workshop_id)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_payments_date_workshop ON client_payments (date, workshop_id)');
  }

  // Convenience methods
  Future<int> insert(String table, Map<String, dynamic> data, {ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.replace}) async {
    final db = await database;
    final result = await db.insert(table, data, conflictAlgorithm: conflictAlgorithm);
    BackupService.autoSave(); // fire-and-forget
    return result;
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
  }) async {
    final db = await database;
    return await db.query(table, where: where, whereArgs: whereArgs, orderBy: orderBy);
  }

  Future<int> update(
    String table,
    Map<String, dynamic> data, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    final result = await db.update(table, data, where: where, whereArgs: whereArgs);
    BackupService.autoSave();
    return result;
  }

  Future<int> delete(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    final db = await database;
    final result = await db.delete(table, where: where, whereArgs: whereArgs);
    BackupService.autoSave();
    return result;
  }

  Future<List<Map<String, dynamic>>> rawQuery(String sql, [List<dynamic>? arguments]) async {
    final db = await database;
    return await db.rawQuery(sql, arguments);
  }

  Future<void> closeDatabase() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
