import '../../domain/entities/holding.dart';
import '../../domain/entities/trade_order.dart';
import '../../domain/repositories/trading_repository.dart';
import '../datasources/sqlite_data_source.dart';

class TradingRepositoryImpl implements TradingRepository {
  TradingRepositoryImpl(this._dataSource);

  final SqliteDataSource _dataSource;

  @override
  Future<List<Holding>> getHoldings() => _dataSource.getHoldings();

  @override
  Future<List<TradeOrder>> getOrders() => _dataSource.getOrders();

  @override
  Future<int> getBalancePaise() => _dataSource.getBalancePaise();

  @override
  Future<TradeOrder> placeOrder({
    required String symbol,
    required String side,
    required int quantity,
    required int pricePaise,
  }) => _dataSource.executeOrder(
    symbol: symbol,
    side: side,
    quantity: quantity,
    pricePaise: pricePaise,
  );
}
