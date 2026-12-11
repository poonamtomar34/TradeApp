import '../../data/datasources/mock_market_data_source.dart';
import '../../data/datasources/sqlite_data_source.dart';
import '../../data/repositories/market_repository_impl.dart';
import '../../data/repositories/trading_repository_impl.dart';
import '../../data/repositories/watchlist_repository_impl.dart';
import '../../domain/repositories/market_repository.dart';
import '../../domain/repositories/trading_repository.dart';
import '../../domain/repositories/watchlist_repository.dart';
import '../database/app_database.dart';

class AppDependencies {
  AppDependencies._({
    required this.marketRepository,
    required this.watchlistRepository,
    required this.tradingRepository,
  });

  final MarketRepository marketRepository;
  final WatchlistRepository watchlistRepository;
  final TradingRepository tradingRepository;

  static Future<AppDependencies> create() async {
    final database = AppDatabase.instance;
    await database.database;
    final sqlite = SqliteDataSource(database);
    return AppDependencies._(
      marketRepository: MarketRepositoryImpl(
        MockMarketDataSource(ticksPerSecondPerStock: 1),
      ),
      watchlistRepository: WatchlistRepositoryImpl(sqlite),
      tradingRepository: TradingRepositoryImpl(sqlite),
    );
  }
}
