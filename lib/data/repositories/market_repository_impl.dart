import '../../domain/entities/market_quote.dart';
import '../../domain/repositories/market_repository.dart';
import '../datasources/mock_market_data_source.dart';

class MarketRepositoryImpl implements MarketRepository {
  MarketRepositoryImpl(this._dataSource);

  final MockMarketDataSource _dataSource;

  @override
  Map<String, MarketQuote> get currentQuotes => _dataSource.currentQuotes;

  @override
  Stream<MarketQuote> get ticks => _dataSource.ticks;

  @override
  void start() => _dataSource.start();

  @override
  Future<void> dispose() => _dataSource.dispose();
}
