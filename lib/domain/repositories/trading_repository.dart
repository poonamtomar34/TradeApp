import '../entities/holding.dart';
import '../entities/trade_order.dart';

abstract interface class TradingRepository {
  Future<List<Holding>> getHoldings();
  Future<List<TradeOrder>> getOrders();
  Future<int> getBalancePaise();
  Future<TradeOrder> placeOrder({
    required String symbol,
    required String side,
    required int quantity,
    required int pricePaise,
  });
}
