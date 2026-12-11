import '../../../domain/entities/market_quote.dart';

class MarketState {
  const MarketState({required this.quotes});

  final Map<String, MarketQuote> quotes;
}
