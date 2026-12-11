import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'database_factory_initializer.dart';

class AppDatabase {
  AppDatabase._([this._database]);

  static final AppDatabase instance = AppDatabase._();
  Database? _database;

  static Future<AppDatabase> inMemory() async {
    sqfliteFfiInit();
    final database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: _configure,
        onCreate: _createSchema,
        onUpgrade: _upgradeSchema,
      ),
    );
    return AppDatabase._(database);
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    if (kIsWeb) {
      initializeWebDatabaseFactory();
    } else if ((defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final databasePath = path.join(await getDatabasesPath(), 'market_mate.db');
    _database = await openDatabase(
      databasePath,
      version: 2,
      onConfigure: _configure,
      onCreate: _createSchema,
      onUpgrade: _upgradeSchema,
    );
    return _database!;
  }

  Future<void> close() async {
    final database = _database;
    if (database == null) return;
    await database.close();
    _database = null;
  }
}

Future<void> _configure(Database db) async {
  await db.execute('PRAGMA foreign_keys = ON');
}

Future<void> _createSchema(Database db, int version) async {
  await db.execute('''
    CREATE TABLE watchlists (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE watchlist_stocks (
      watchlist_id INTEGER NOT NULL,
      symbol TEXT NOT NULL,
      position INTEGER NOT NULL,
      PRIMARY KEY (watchlist_id, symbol),
      FOREIGN KEY (watchlist_id) REFERENCES watchlists (id) ON DELETE CASCADE
    )
  ''');
  await db.execute('''
    CREATE TABLE holdings (
      symbol TEXT PRIMARY KEY,
      quantity INTEGER NOT NULL,
      average_price_paise INTEGER NOT NULL,
      cost_basis_paise INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE orders (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      symbol TEXT NOT NULL,
      side TEXT NOT NULL,
      quantity INTEGER NOT NULL,
      price_paise INTEGER NOT NULL,
      created_at TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE app_settings (
      key TEXT PRIMARY KEY,
      value INTEGER NOT NULL
    )
  ''');
  await db.insert('app_settings', {
    'key': 'wallet_balance_paise',
    'value': 100000000,
  });
  final watchlistId = await db.insert('watchlists', {'name': 'My Watchlist'});
  const symbols = ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK'];
  for (var index = 0; index < symbols.length; index++) {
    await db.insert('watchlist_stocks', {
      'watchlist_id': watchlistId,
      'symbol': symbols[index],
      'position': index,
    });
  }
}

Future<void> _upgradeSchema(Database db, int oldVersion, int newVersion) async {
  if (oldVersion < 2) {
    await db.execute(
      'ALTER TABLE holdings ADD COLUMN cost_basis_paise INTEGER NOT NULL DEFAULT 0',
    );
    await db.execute(
      'UPDATE holdings SET cost_basis_paise = quantity * average_price_paise',
    );
  }
}
