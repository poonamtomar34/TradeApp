import '../../../domain/entities/watchlist.dart';

class WatchlistState {
  const WatchlistState({
    this.watchlists = const [],
    this.isLoading = true,
    this.error,
  });

  final List<Watchlist> watchlists;
  final bool isLoading;
  final String? error;
}
