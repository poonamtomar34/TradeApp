class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.costBasisPaise,
  });

  final String symbol;
  final int quantity;
  final int costBasisPaise;

  int get averagePricePaise => (costBasisPaise + quantity ~/ 2) ~/ quantity;

  int get investedPaise => costBasisPaise;
}
