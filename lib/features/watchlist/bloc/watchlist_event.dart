sealed class WatchlistEvent {}

final class LoadWatchlists extends WatchlistEvent {}

final class CreateWatchlist extends WatchlistEvent {
  CreateWatchlist(this.name);
  final String name;
}

final class RenameWatchlist extends WatchlistEvent {
  RenameWatchlist(this.id, this.name);
  final int id;
  final String name;
}

final class DeleteWatchlist extends WatchlistEvent {
  DeleteWatchlist(this.id);
  final int id;
}

final class AddStockToWatchlist extends WatchlistEvent {
  AddStockToWatchlist(this.id, this.symbol);
  final int id;
  final String symbol;
}

final class RemoveStockFromWatchlist extends WatchlistEvent {
  RemoveStockFromWatchlist(this.id, this.symbol);
  final int id;
  final String symbol;
}

final class ReorderWatchlistStocks extends WatchlistEvent {
  ReorderWatchlistStocks(this.id, this.symbols);
  final int id;
  final List<String> symbols;
}
