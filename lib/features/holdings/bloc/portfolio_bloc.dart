import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/datasources/sqlite_data_source.dart';
import '../../../domain/entities/holding.dart';
import '../../../domain/entities/trade_order.dart';
import '../../../domain/repositories/trading_repository.dart';

class PortfolioState {
  const PortfolioState({
    this.holdings = const [],
    this.orders = const [],
    this.balancePaise = 0,
    this.isLoading = true,
    this.isSubmitting = false,
    this.error,
    this.completedOrder,
  });

  final List<Holding> holdings;
  final List<TradeOrder> orders;
  final int balancePaise;
  final bool isLoading;
  final bool isSubmitting;
  final String? error;
  final TradeOrder? completedOrder;
}

sealed class PortfolioEvent {}

final class LoadPortfolio extends PortfolioEvent {}

final class PlaceTrade extends PortfolioEvent {
  PlaceTrade({
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.pricePaise,
  });

  final String symbol;
  final String side;
  final int quantity;
  final int pricePaise;
}

class PortfolioBloc extends Bloc<PortfolioEvent, PortfolioState> {
  PortfolioBloc(this._repository) : super(const PortfolioState()) {
    on<PortfolioEvent>(_onEvent, transformer: sequential());
    add(LoadPortfolio());
  }

  final TradingRepository _repository;

  Future<void> _onEvent(
    PortfolioEvent event,
    Emitter<PortfolioState> emit,
  ) async {
    switch (event) {
      case LoadPortfolio():
        await _load(emit);
      case PlaceTrade():
        await _placeTrade(event, emit);
    }
  }

  Future<void> _load(Emitter<PortfolioState> emit) async {
    try {
      final values = await Future.wait([
        _repository.getHoldings(),
        _repository.getOrders(),
        _repository.getBalancePaise(),
      ]);
      emit(
        PortfolioState(
          holdings: values[0] as List<Holding>,
          orders: values[1] as List<TradeOrder>,
          balancePaise: values[2] as int,
          isLoading: false,
        ),
      );
    } catch (error) {
      emit(
        PortfolioState(
          holdings: state.holdings,
          orders: state.orders,
          balancePaise: state.balancePaise,
          isLoading: false,
          error: 'Could not load portfolio: $error',
        ),
      );
    }
  }

  Future<void> _placeTrade(
    PlaceTrade event,
    Emitter<PortfolioState> emit,
  ) async {
    emit(
      PortfolioState(
        holdings: state.holdings,
        orders: state.orders,
        balancePaise: state.balancePaise,
        isLoading: false,
        isSubmitting: true,
      ),
    );
    try {
      final order = await _repository.placeOrder(
        symbol: event.symbol,
        side: event.side,
        quantity: event.quantity,
        pricePaise: event.pricePaise,
      );
      final values = await Future.wait([
        _repository.getHoldings(),
        _repository.getOrders(),
        _repository.getBalancePaise(),
      ]);
      emit(
        PortfolioState(
          holdings: values[0] as List<Holding>,
          orders: values[1] as List<TradeOrder>,
          balancePaise: values[2] as int,
          isLoading: false,
          completedOrder: order,
        ),
      );
    } on TradeException catch (error) {
      emit(
        PortfolioState(
          holdings: state.holdings,
          orders: state.orders,
          balancePaise: state.balancePaise,
          isLoading: false,
          error: error.message,
        ),
      );
    } catch (error) {
      emit(
        PortfolioState(
          holdings: state.holdings,
          orders: state.orders,
          balancePaise: state.balancePaise,
          isLoading: false,
          error: 'Order failed: $error',
        ),
      );
    }
  }
}
