import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction_record.dart';
import '../models/wallet.dart';
import 'db_factory.dart';

/// Default wallets seeded on first run / upgrade, in display order.
const _defaultWalletNames = [
  'Alfalah',
  'JazzCash',
  'EasyPaisa',
  'Savings',
  'Nayapay',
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
      version: 5,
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
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    const uuid = Uuid();
    final batch = db.batch();
    for (var i = 0; i < _defaultWalletNames.length; i++) {
      batch.insert('wallets', {
        'id': uuid.v4(),
        'name': _defaultWalletNames[i],
        'balance': 0.0,
        'sort_order': i,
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
        counts_as_cash INTEGER NOT NULL DEFAULT 1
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
}
