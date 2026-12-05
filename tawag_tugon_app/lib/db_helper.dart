import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'seed_data.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tawag_tugon.db');
    return _database!;
  }

  // Bump this whenever seed_data.dart changes: onUpgrade replaces the
  // bundled contacts, so an APK update delivers the new numbers even to
  // phones that never reach a sync server.
  static const int _dbVersion = 10;

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _seedContacts(Database db) async {
    await db.delete('contacts');
    for (final contact in seedContacts) {
      await db.insert('contacts', contact);
    }
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
    CREATE TABLE contacts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      phone_number TEXT NOT NULL,
      extension TEXT,
      ext_pauses INTEGER NOT NULL DEFAULT 2,
      note TEXT,
      category TEXT NOT NULL,
      priority INTEGER NOT NULL,
      protocol TEXT NOT NULL,
      tenant_id INTEGER NOT NULL
    )
    ''');
    await _seedContacts(db);
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 5) {
      // v5: speed dialer only. News is gone; contacts gain the PBX local.
      await db.execute('DROP TABLE IF EXISTS news');
      await db.execute('ALTER TABLE contacts ADD COLUMN extension TEXT');
      await db.execute(
        'ALTER TABLE contacts ADD COLUMN ext_pauses INTEGER NOT NULL DEFAULT 2',
      );
    }
    if (oldVersion < 7) {
      // v7: short note shown under a number ("Works from any network").
      await db.execute('ALTER TABLE contacts ADD COLUMN note TEXT');
    }
    await _seedContacts(db);
  }

  Future<List<Map<String, dynamic>>> getContacts() async {
    final db = await instance.database;
    return await db.query('contacts', orderBy: 'priority DESC');
  }

  /// Replaces every contact in one transaction, so a sync that dies halfway
  /// can't leave the phone with an empty directory.
  Future<void> replaceContacts(List<Map<String, dynamic>> contacts) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete('contacts');
      for (final contact in contacts) {
        await txn.insert('contacts', contact);
      }
    });
  }
}
