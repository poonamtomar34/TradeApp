import '../entities/market_quote.dart';

abstract interface class MarketRepository {
  Map<String, MarketQuote> get currentQuotes;
  Stream<MarketQuote> get ticks;
  void start();
  Future<void> dispose();
}
