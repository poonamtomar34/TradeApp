import 'stock.dart';

class MarketQuote {
  const MarketQuote({
    required this.stock,
    required this.pricePaise,
    required this.previousClosePaise,
    required this.updatedAt,
    required this.direction,
  });

  final Stock stock;
  final int pricePaise;
  final int previousClosePaise;
  final DateTime updatedAt;
  final int direction;

  int get changePaise => pricePaise - previousClosePaise;

  double get changePercent => changePaise * 100 / previousClosePaise;
}
