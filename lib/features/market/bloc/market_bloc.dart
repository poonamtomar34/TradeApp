import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/repositories/market_repository.dart';
import 'market_event.dart';
import 'market_state.dart';

class MarketBloc extends Bloc<MarketEvent, MarketState> {
  MarketBloc(this._repository)
    : super(MarketState(quotes: _repository.currentQuotes)) {
    on<MarketTickReceived>((event, emit) {
      emit(
        MarketState(
          quotes: {...state.quotes, event.quote.stock.symbol: event.quote},
        ),
      );
    });
    _repository.start();
    _subscription = _repository.ticks.listen(
      (quote) => add(MarketTickReceived(quote)),
      onError: addError,
    );
  }

  final MarketRepository _repository;
  late final StreamSubscription _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await _repository.dispose();
    await super.close();
  }
}
