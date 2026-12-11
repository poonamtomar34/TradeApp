class TradeOrder {
  const TradeOrder({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.pricePaise,
    required this.createdAt,
  });

  final int id;
  final String symbol;
  final String side;
  final int quantity;
  final int pricePaise;
  final DateTime createdAt;

  int get totalPaise => quantity * pricePaise;
}
