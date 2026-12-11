import '../../../domain/entities/market_quote.dart';

sealed class MarketEvent {}

final class MarketTickReceived extends MarketEvent {
  MarketTickReceived(this.quote);

  final MarketQuote quote;
}
