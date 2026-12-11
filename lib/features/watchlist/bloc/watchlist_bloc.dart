import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/repositories/watchlist_repository.dart';
import 'watchlist_event.dart';
import 'watchlist_state.dart';

class WatchlistBloc extends Bloc<WatchlistEvent, WatchlistState> {
  WatchlistBloc(this._repository) : super(const WatchlistState()) {
    on<WatchlistEvent>(_onEvent, transformer: sequential());
    add(LoadWatchlists());
  }

  final WatchlistRepository _repository;

  Future<void> _onEvent(
    WatchlistEvent event,
    Emitter<WatchlistState> emit,
  ) async {
    switch (event) {
      case LoadWatchlists():
        await _load(emit);
      case CreateWatchlist(:final name):
        await _mutate(emit, () => _repository.createWatchlist(name));
      case RenameWatchlist(:final id, :final name):
        await _mutate(emit, () => _repository.renameWatchlist(id, name));
      case DeleteWatchlist(:final id):
        await _mutate(emit, () => _repository.deleteWatchlist(id));
      case AddStockToWatchlist(:final id, :final symbol):
        await _mutate(emit, () => _repository.addStock(id, symbol));
      case RemoveStockFromWatchlist(:final id, :final symbol):
        await _mutate(emit, () => _repository.removeStock(id, symbol));
      case ReorderWatchlistStocks(:final id, :final symbols):
        await _mutate(emit, () => _repository.reorderStocks(id, symbols));
    }
  }

  Future<void> _mutate(
    Emitter<WatchlistState> emit,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      await _load(emit);
    } catch (error) {
      emit(
        WatchlistState(
          watchlists: state.watchlists,
          isLoading: false,
          error: 'Could not update watchlist: $error',
        ),
      );
    }
  }

  Future<void> _load(Emitter<WatchlistState> emit) async {
    try {
      emit(
        WatchlistState(
          watchlists: await _repository.getWatchlists(),
          isLoading: false,
        ),
      );
    } catch (error) {
      emit(
        WatchlistState(
          watchlists: state.watchlists,
          isLoading: false,
          error: 'Could not load watchlists: $error',
        ),
      );
    }
  }
}
