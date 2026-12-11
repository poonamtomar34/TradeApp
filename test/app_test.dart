import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade_app/core/database/app_database.dart';
import 'package:trade_app/core/utils/formatters.dart';
import 'package:trade_app/core/widgets/stock_quote_tile.dart';
import 'package:trade_app/data/datasources/mock_market_data_source.dart';
import 'package:trade_app/data/datasources/sqlite_data_source.dart';
import 'package:trade_app/data/repositories/trading_repository_impl.dart';
import 'package:trade_app/data/repositories/watchlist_repository_impl.dart';
import 'package:trade_app/domain/entities/market_quote.dart';
import 'package:trade_app/domain/entities/stock.dart';
import 'package:trade_app/domain/repositories/market_repository.dart';
import 'package:trade_app/features/market/bloc/market_bloc.dart';

void main() {
  group('formatRupees', () {
    test('formats paise with Indian digit grouping', () {
      expect(formatRupees(1234567890), '₹1,23,45,678.90');
    });

    test('formats negative and signed amounts without losing paise', () {
      expect(formatRupees(-125), '-₹1.25');
      expect(formatRupees(125, showSign: true), '+₹1.25');
      expect(formatRupees(0), '₹0.00');
    });
  });

  test(
    'mock feed starts with all stocks and continuously emits ticks',
    () async {
      final feed = MockMarketDataSource(ticksPerSecondPerStock: 5);
      expect(
        feed.currentQuotes.keys.toSet(),
        Stock.all.map((s) => s.symbol).toSet(),
      );
      final startedAt = DateTime.now();
      feed.start();
      final tick = await feed.ticks
          .firstWhere((quote) => quote.updatedAt.isAfter(startedAt))
          .timeout(const Duration(seconds: 2));
      expect(
        Stock.all.map((stock) => stock.symbol),
        contains(tick.stock.symbol),
      );
      await feed.dispose();
    },
  );

  testWidgets('stock quote tile fits a narrow available width', (tester) async {
    final bloc = MarketBloc(_StaticMarketRepository());
    await tester.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 82,
              child: StockQuoteTile(
                symbol: 'TCS',
                onTap: _emptyCallback,
                trailing: IconButton(
                  onPressed: _emptyCallback,
                  icon: Icon(Icons.close),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  test(
    'SQLite orders atomically update wallet, average cost, holdings, history',
    () async {
      final database = await AppDatabase.inMemory();
      try {
        final repository = TradingRepositoryImpl(SqliteDataSource(database));
        const startingBalance = 100000000;
        await repository.placeOrder(
          symbol: 'RELIANCE',
          side: 'BUY',
          quantity: 3,
          pricePaise: 12345,
        );
        await repository.placeOrder(
          symbol: 'RELIANCE',
          side: 'BUY',
          quantity: 2,
          pricePaise: 12346,
        );

        final afterBuys = (await repository.getHoldings()).single;
        expect(afterBuys.quantity, 5);
        expect(afterBuys.costBasisPaise, 61727);
        expect(afterBuys.averagePricePaise, 12345);
        expect(await repository.getBalancePaise(), startingBalance - 61727);

        await repository.placeOrder(
          symbol: 'RELIANCE',
          side: 'SELL',
          quantity: 2,
          pricePaise: 13000,
        );
        final afterSell = (await repository.getHoldings()).single;
        expect(afterSell.quantity, 3);
        expect(afterSell.costBasisPaise, 37036);
        expect(await repository.getBalancePaise(), startingBalance - 35727);
        expect((await repository.getOrders()).length, 3);

        await expectLater(
          repository.placeOrder(
            symbol: 'RELIANCE',
            side: 'SELL',
            quantity: 4,
            pricePaise: 13000,
          ),
          throwsA(isA<TradeException>()),
        );
        expect((await repository.getHoldings()).single.quantity, 3);
        expect((await repository.getOrders()).length, 3);
      } finally {
        await database.close();
      }
    },
  );

  test('SQLite watchlists preserve edits, order, and stock removal', () async {
    final database = await AppDatabase.inMemory();
    try {
      final repository = WatchlistRepositoryImpl(SqliteDataSource(database));
      final original = (await repository.getWatchlists()).single;
      final customId = await repository.createWatchlist('Research');
      await repository.addStock(customId, 'SBIN');
      await repository.addStock(customId, 'ITC');
      await repository.addStock(customId, 'RELIANCE');
      await repository.renameWatchlist(customId, 'Banks');
      await repository.reorderStocks(customId, ['ITC', 'RELIANCE', 'SBIN']);
      final reordered = (await repository.getWatchlists()).singleWhere(
        (list) => list.id == customId,
      );
      expect(reordered.symbols, ['ITC', 'RELIANCE', 'SBIN']);
      await repository.removeStock(customId, 'SBIN');

      final lists = await repository.getWatchlists();
      expect(lists.map((list) => list.id), contains(original.id));
      expect(
        lists.singleWhere((list) => list.id == original.id).symbols,
        contains('RELIANCE'),
      );
      final custom = lists.singleWhere((list) => list.id == customId);
      expect(custom.name, 'Banks');
      expect(custom.symbols, ['ITC', 'RELIANCE']);

      await repository.deleteWatchlist(original.id);
      expect((await repository.getWatchlists()).single.id, customId);
    } finally {
      await database.close();
    }
  });
}

void _emptyCallback() {}

class _StaticMarketRepository implements MarketRepository {
  @override
  Map<String, MarketQuote> get currentQuotes => {
    for (final stock in Stock.all)
      stock.symbol: MarketQuote(
        stock: stock,
        pricePaise: stock.initialPricePaise,
        previousClosePaise: stock.initialPricePaise,
        updatedAt: DateTime.now(),
        direction: 0,
      ),
  };

  @override
  Stream<MarketQuote> get ticks => const Stream.empty();

  @override
  void start() {}

  @override
  Future<void> dispose() async {}
}
