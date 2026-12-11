import '../entities/watchlist.dart';

abstract interface class WatchlistRepository {
  Future<List<Watchlist>> getWatchlists();
  Future<int> createWatchlist(String name);
  Future<void> renameWatchlist(int id, String name);
  Future<void> deleteWatchlist(int id);
  Future<void> addStock(int id, String symbol);
  Future<void> removeStock(int id, String symbol);
  Future<void> reorderStocks(int id, List<String> symbols);
}
