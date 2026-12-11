import 'dart:async';
import 'dart:math';

import '../../domain/entities/market_quote.dart';
import '../../domain/entities/stock.dart';

class MockMarketDataSource {
  MockMarketDataSource({this.ticksPerSecondPerStock = 1});

  final int ticksPerSecondPerStock;
  final _random = Random();
  final _controller = StreamController<MarketQuote>.broadcast();
  final Map<String, MarketQuote> _quotes = {
    for (final stock in Stock.all)
      stock.symbol: MarketQuote(
        stock: stock,
        pricePaise: stock.initialPricePaise,
        previousClosePaise: stock.initialPricePaise,
        updatedAt: DateTime.now(),
        direction: 0,
      ),
  };
  Timer? _timer;

  Stream<MarketQuote> get ticks => _controller.stream;

  Map<String, MarketQuote> get currentQuotes => Map.unmodifiable(_quotes);

  void start() {
    if (_timer != null) return;
    final tickRate = ticksPerSecondPerStock.clamp(1, 20);
    _timer = Timer.periodic(Duration(milliseconds: max(1, 1000 ~/ tickRate)), (
      _,
    ) {
      for (final stock in Stock.all) {
        final previous = _quotes[stock.symbol]!;
        final maximumMovement = max(1, previous.pricePaise ~/ 10000);
        final movement =
            _random.nextInt(maximumMovement * 2 + 1) - maximumMovement;
        final nextPrice = max(1, previous.pricePaise + movement);
        final next = MarketQuote(
          stock: stock,
          pricePaise: nextPrice,
          previousClosePaise: previous.previousClosePaise,
          updatedAt: DateTime.now(),
          direction: nextPrice.compareTo(previous.pricePaise),
        );
        _quotes[stock.symbol] = next;
        _controller.add(next);
      }
    });
  }

  Future<void> dispose() async {
    _timer?.cancel();
    await _controller.close();
  }
}
