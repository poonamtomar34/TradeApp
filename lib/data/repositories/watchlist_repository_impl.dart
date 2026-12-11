import '../../domain/entities/watchlist.dart';
import '../../domain/repositories/watchlist_repository.dart';
import '../datasources/sqlite_data_source.dart';

class WatchlistRepositoryImpl implements WatchlistRepository {
  WatchlistRepositoryImpl(this._dataSource);

  final SqliteDataSource _dataSource;

  @override
  Future<List<Watchlist>> getWatchlists() => _dataSource.getWatchlists();

  @override
  Future<int> createWatchlist(String name) => _dataSource.createWatchlist(name);

  @override
  Future<void> renameWatchlist(int id, String name) =>
      _dataSource.renameWatchlist(id, name);

  @override
  Future<void> deleteWatchlist(int id) => _dataSource.deleteWatchlist(id);

  @override
  Future<void> addStock(int id, String symbol) =>
      _dataSource.addStock(id, symbol);

  @override
  Future<void> removeStock(int id, String symbol) =>
      _dataSource.removeStock(id, symbol);

  @override
  Future<void> reorderStocks(int id, List<String> symbols) =>
      _dataSource.reorderStocks(id, symbols);
}
