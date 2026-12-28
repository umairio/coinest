import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction_record.dart';
import '../models/wallet.dart';
import 'db_factory.dart';

const _defaultWalletIconKey = 'account_balance_wallet';
const _defaultWalletColorValue = 0xFF00BFA5;

class _DefaultWalletSeed {
  final String name;
  final String iconKey;
  final int colorValue;

  const _DefaultWalletSeed(this.name, this.iconKey, this.colorValue);
}

/// Default wallets seeded on first run / upgrade, in display order.
const _defaultWallets = [
  _DefaultWalletSeed('Alfalah', 'account_balance', 0xFF8B1E3F),
  _DefaultWalletSeed('JazzCash', 'smartphone', 0xFFE01F27),
  _DefaultWalletSeed('Nayapay', 'smartphone', 0xFF00B8A9),
  _DefaultWalletSeed('EasyPaisa', 'smartphone', 0xFF2E9E4F),
  _DefaultWalletSeed('Savings', 'savings', 0xFFC9A227),
];

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('expenses.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    configureDatabaseFactory();
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 7,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await _createTransactionsTable(db);
    await _createWalletsTable(db);
  }

  Future<void> _createWalletsTable(Database db) async {
    await db.execute('''
      CREATE TABLE wallets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        icon_key TEXT NOT NULL DEFAULT '$_defaultWalletIconKey',
        color_value INTEGER NOT NULL DEFAULT $_defaultWalletColorValue
      )
    ''');
    const uuid = Uuid();
    final batch = db.batch();
    for (var i = 0; i < _defaultWallets.length; i++) {
      final wallet = _defaultWallets[i];
      batch.insert('wallets', {
        'id': uuid.v4(),
        'name': wallet.name,
        'balance': 0.0,
        'sort_order': i,
        'icon_key': wallet.iconKey,
        'color_value': wallet.colorValue,
      });
    }
    await batch.commit(noResult: true);
  }

  Future<void> _createTransactionsTable(Database db) async {
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL CHECK (type IN ('expense','income')),
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        contact TEXT,
        counts_as_cash INTEGER NOT NULL DEFAULT 1,
        wallet_id TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_transactions_type_date ON transactions(type, date)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createTransactionsTable(db);
      final tableExists = Sqflite.firstIntValue(await db.rawQuery(
            "SELECT count(*) FROM sqlite_master WHERE type='table' AND name='expenses'",
          )) ==
          1;
      if (tableExists) {
        await db.execute('''
          INSERT INTO transactions (id, type, category, amount, date, description)
          SELECT id, 'expense', category, amount, date, description FROM expenses
        ''');
        await db.execute('DROP TABLE expenses');
      }
    }
    if (oldVersion < 3) {
      await _createWalletsTable(db);
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE transactions ADD COLUMN contact TEXT');
    }
    if (oldVersion < 5) {
      await db.execute(
        'ALTER TABLE transactions ADD COLUMN counts_as_cash INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (oldVersion < 6) {
      await _ensureWalletStyleColumns(db);
    }
    if (oldVersion < 7) {
      await db.execute('ALTER TABLE transactions ADD COLUMN wallet_id TEXT');
    }
  }

  Future<void> _ensureWalletStyleColumns(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(wallets)');
    final names = columns.map((column) => column['name'] as String).toSet();

    if (!names.contains('icon_key')) {
      await db.execute(
        "ALTER TABLE wallets ADD COLUMN icon_key TEXT NOT NULL DEFAULT '$_defaultWalletIconKey'",
      );
    }
    if (!names.contains('color_value')) {
      await db.execute(
        'ALTER TABLE wallets ADD COLUMN color_value INTEGER NOT NULL DEFAULT $_defaultWalletColorValue',
      );
    }

    final batch = db.batch();
    for (final wallet in _defaultWallets) {
      batch.update(
        'wallets',
        {
          'icon_key': wallet.iconKey,
          'color_value': wallet.colorValue,
        },
        where: 'name = ?',
        whereArgs: [wallet.name],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> insertTransaction(TransactionRecord transaction) async {
    final db = await database;
    await db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Inserts many transactions in one batch (used by CSV import). Returns
  /// the number of rows inserted.
  Future<int> insertTransactions(List<TransactionRecord> transactions) async {
    if (transactions.isEmpty) return 0;
    final db = await database;
    final batch = db.batch();
    for (final t in transactions) {
      batch.insert(
        'transactions',
        t.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
    return transactions.length;
  }

  Future<List<TransactionRecord>> getAllTransactions() async {
    final db = await database;
    final maps = await db.query('transactions', orderBy: 'date DESC');
    return maps.map(TransactionRecord.fromMap).toList();
  }

  Future<TransactionRecord?> getTransactionById(String id) async {
    final db = await database;
    final maps = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return maps.isEmpty ? null : TransactionRecord.fromMap(maps.single);
  }

  Future<List<TransactionRecord>> getTransactionsByMonth(DateTime month) async {
    final db = await database;
    final startOfMonth = DateTime(month.year, month.month, 1);
    final endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

    final maps = await db.query(
      'transactions',
      where: 'date BETWEEN ? AND ?',
      whereArgs: [startOfMonth.toIso8601String(), endOfMonth.toIso8601String()],
      orderBy: 'date DESC',
    );
    return maps.map(TransactionRecord.fromMap).toList();
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAllTransactions() async {
    final db = await database;
    await db.delete('transactions');
  }

  Future<void> updateTransaction(TransactionRecord transaction) async {
    final db = await database;
    await db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  /// Swaps every transaction and wallet for the given ones (used by backup
  /// restore). Runs in one database transaction, so a failure changes nothing.
  Future<void> replaceAll(
      List<TransactionRecord> transactions, List<Wallet> wallets) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('wallets');
      final batch = txn.batch();
      for (final t in transactions) {
        batch.insert('transactions', t.toMap());
      }
      for (final w in wallets) {
        batch.insert('wallets', w.toMap());
      }
      await batch.commit(noResult: true);
    });
  }

  // ---- Wallets ----

  Future<List<Wallet>> getAllWallets() async {
    final db = await database;
    final maps = await db.query('wallets', orderBy: 'sort_order ASC');
    return maps.map(Wallet.fromMap).toList();
  }

  Future<void> updateWalletBalance(String id, double balance) async {
    final db = await database;
    await db.update(
      'wallets',
      {'balance': balance},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> insertWallet(Wallet wallet) async {
    final db = await database;
    await db.insert(
      'wallets',
      wallet.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateWallet(Wallet wallet) async {
    final db = await database;
    await db.update(
      'wallets',
      wallet.toMap(),
      where: 'id = ?',
      whereArgs: [wallet.id],
    );
  }

  Future<void> deleteWallet(String id) async {
    final db = await database;
    await db.delete('wallets', where: 'id = ?', whereArgs: [id]);
  }
}
