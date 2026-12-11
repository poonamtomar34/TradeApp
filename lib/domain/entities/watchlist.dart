class Watchlist {
  const Watchlist({
    required this.id,
    required this.name,
    required this.symbols,
  });

  final int id;
  final String name;
  final List<String> symbols;
}
