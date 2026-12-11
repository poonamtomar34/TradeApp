import 'package:sqflite/sqflite.dart';

import '../../core/database/app_database.dart';
import '../../domain/entities/holding.dart';
import '../../domain/entities/trade_order.dart';
import '../../domain/entities/watchlist.dart';

const _maxExactInteger = 9007199254740991;

class SqliteDataSource {
  SqliteDataSource(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<Watchlist>> getWatchlists() async {
    final db = await _appDatabase.database;
    final rows = await db.query('watchlists', orderBy: 'id');
    final lists = <Watchlist>[];
    for (final row in rows) {
      final id = row['id'] as int;
      final stockRows = await db.query(
        'watchlist_stocks',
        where: 'watchlist_id = ?',
        whereArgs: [id],
        orderBy: 'position',
      );
      lists.add(
        Watchlist(
          id: id,
          name: row['name'] as String,
          symbols: stockRows.map((stock) => stock['symbol'] as String).toList(),
        ),
      );
    }
    return lists;
  }

  Future<int> createWatchlist(String name) async {
    final db = await _appDatabase.database;
    return db.insert('watchlists', {'name': name});
  }

  Future<void> renameWatchlist(int id, String name) async {
    final db = await _appDatabase.database;
    final changed = await db.update(
      'watchlists',
      {'name': name},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed == 0) throw StateError('Watchlist no longer exists.');
  }

  Future<void> deleteWatchlist(int id) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.delete(
        'watchlist_stocks',
        where: 'watchlist_id = ?',
        whereArgs: [id],
      );
      await txn.delete('watchlists', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> addStock(int watchlistId, String symbol) async {
    final db = await _appDatabase.database;
    final current = await db.query(
      'watchlist_stocks',
      columns: ['position'],
      where: 'watchlist_id = ?',
      whereArgs: [watchlistId],
      orderBy: 'position DESC',
      limit: 1,
    );
    await db.insert('watchlist_stocks', {
      'watchlist_id': watchlistId,
      'symbol': symbol,
      'position': current.isEmpty ? 0 : (current.first['position'] as int) + 1,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> removeStock(int watchlistId, String symbol) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.delete(
        'watchlist_stocks',
        where: 'watchlist_id = ? AND symbol = ?',
        whereArgs: [watchlistId, symbol],
      );
      await _rewritePositions(txn, watchlistId);
    });
  }

  Future<void> reorderStocks(int watchlistId, List<String> symbols) async {
    final db = await _appDatabase.database;
    await db.transaction((txn) async {
      for (var index = 0; index < symbols.length; index++) {
        await txn.update(
          'watchlist_stocks',
          {'position': index},
          where: 'watchlist_id = ? AND symbol = ?',
          whereArgs: [watchlistId, symbols[index]],
        );
      }
    });
  }

  Future<void> _rewritePositions(Transaction txn, int watchlistId) async {
    final rows = await txn.query(
      'watchlist_stocks',
      columns: ['symbol'],
      where: 'watchlist_id = ?',
      whereArgs: [watchlistId],
      orderBy: 'position',
    );
    for (var index = 0; index < rows.length; index++) {
      await txn.update(
        'watchlist_stocks',
        {'position': index},
        where: 'watchlist_id = ? AND symbol = ?',
        whereArgs: [watchlistId, rows[index]['symbol']],
      );
    }
  }

  Future<List<Holding>> getHoldings() async {
    final db = await _appDatabase.database;
    final rows = await db.query('holdings');
    return rows
        .map(
          (row) => Holding(
            symbol: row['symbol'] as String,
            quantity: row['quantity'] as int,
            costBasisPaise: row['cost_basis_paise'] as int,
          ),
        )
        .toList();
  }

  Future<List<TradeOrder>> getOrders() async {
    final db = await _appDatabase.database;
    final rows = await db.query('orders', orderBy: 'id DESC');
    return rows
        .map(
          (row) => TradeOrder(
            id: row['id'] as int,
            symbol: row['symbol'] as String,
            side: row['side'] as String,
            quantity: row['quantity'] as int,
            pricePaise: row['price_paise'] as int,
            createdAt: DateTime.parse(row['created_at'] as String),
          ),
        )
        .toList();
  }

  Future<int> getBalancePaise() async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['wallet_balance_paise'],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('Wallet balance is missing from storage.');
    }
    return rows.first['value'] as int;
  }

  Future<TradeOrder> executeOrder({
    required String symbol,
    required String side,
    required int quantity,
    required int pricePaise,
  }) async {
    if (side != 'BUY' && side != 'SELL') {
      throw const TradeException('Choose Buy or Sell.');
    }
    if (quantity < 1) {
      throw const TradeException('Quantity must be a positive whole number.');
    }
    if (pricePaise < 1) {
      throw const TradeException('The current market price is not valid.');
    }
    if (pricePaise > _maxExactInteger ~/ quantity) {
      throw const TradeException('Order value is too large.');
    }
    final db = await _appDatabase.database;
    return db.transaction((txn) async {
      final orderValue = quantity * pricePaise;
      final existing = await txn.query(
        'holdings',
        where: 'symbol = ?',
        whereArgs: [symbol],
        limit: 1,
      );
      final holding = existing.isEmpty ? null : existing.first;

      if (side == 'BUY') {
        final balanceRows = await txn.query(
          'app_settings',
          columns: ['value'],
          where: 'key = ?',
          whereArgs: ['wallet_balance_paise'],
          limit: 1,
        );
        if (balanceRows.isEmpty) {
          throw StateError('Wallet balance is missing from storage.');
        }
        final balance = balanceRows.first['value'] as int;
        if (orderValue > balance) {
          throw const TradeException('Insufficient balance.');
        }
        await txn.update(
          'app_settings',
          {'value': balance - orderValue},
          where: 'key = ?',
          whereArgs: ['wallet_balance_paise'],
        );
        final oldQuantity = holding?['quantity'] as int? ?? 0;
        final oldCostBasis = holding?['cost_basis_paise'] as int? ?? 0;
        final totalQuantity = oldQuantity + quantity;
        if (totalQuantity < oldQuantity) {
          throw const TradeException('Total share quantity is too large.');
        }
        final newCostBasis = oldCostBasis + orderValue;
        if (newCostBasis < oldCostBasis) {
          throw const TradeException('Total holding value is too large.');
        }
        final newAverage = (newCostBasis + totalQuantity ~/ 2) ~/ totalQuantity;
        await txn.insert('holdings', {
          'symbol': symbol,
          'quantity': totalQuantity,
          'average_price_paise': newAverage,
          'cost_basis_paise': newCostBasis,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      } else {
        final heldQuantity = holding?['quantity'] as int? ?? 0;
        if (quantity > heldQuantity) {
          throw const TradeException('You do not hold enough shares to sell.');
        }
        final remaining = heldQuantity - quantity;
        if (remaining == 0) {
          await txn.delete(
            'holdings',
            where: 'symbol = ?',
            whereArgs: [symbol],
          );
        } else {
          final costBasis = holding!['cost_basis_paise'] as int;
          final removedCost =
              ((BigInt.from(costBasis) * BigInt.from(quantity) +
                          BigInt.from(heldQuantity ~/ 2)) ~/
                      BigInt.from(heldQuantity))
                  .toInt();
          final remainingCost = costBasis - removedCost;
          await txn.update(
            'holdings',
            {
              'quantity': remaining,
              'cost_basis_paise': remainingCost,
              'average_price_paise':
                  (remainingCost + remaining ~/ 2) ~/ remaining,
            },
            where: 'symbol = ?',
            whereArgs: [symbol],
          );
        }
        final balance = await getBalancePaiseForTransaction(txn);
        if (orderValue > _maxExactInteger - balance) {
          throw const TradeException('Wallet balance is too large.');
        }
        await txn.update(
          'app_settings',
          {'value': balance + orderValue},
          where: 'key = ?',
          whereArgs: ['wallet_balance_paise'],
        );
      }

      final createdAt = DateTime.now().toUtc();
      final orderId = await txn.insert('orders', {
        'symbol': symbol,
        'side': side,
        'quantity': quantity,
        'price_paise': pricePaise,
        'created_at': createdAt.toIso8601String(),
      });
      return TradeOrder(
        id: orderId,
        symbol: symbol,
        side: side,
        quantity: quantity,
        pricePaise: pricePaise,
        createdAt: createdAt,
      );
    });
  }

  Future<int> getBalancePaiseForTransaction(Transaction txn) async {
    final rows = await txn.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['wallet_balance_paise'],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('Wallet balance is missing from storage.');
    }
    return rows.first['value'] as int;
  }
}

class TradeException implements Exception {
  const TradeException(this.message);

  final String message;

  @override
  String toString() => message;
}
