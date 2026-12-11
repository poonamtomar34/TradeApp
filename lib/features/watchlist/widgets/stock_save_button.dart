import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/watchlist_bloc.dart';
import '../bloc/watchlist_state.dart';
import 'save_stock_sheet.dart';

class StockSaveButton extends StatelessWidget {
  const StockSaveButton({required this.symbol, super.key});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<WatchlistBloc, WatchlistState, bool>(
      selector: (state) => state.watchlists.any(
        (watchlist) => watchlist.symbols.contains(symbol),
      ),
      builder: (context, isSaved) => IconButton(
        tooltip: isSaved ? 'Manage collections' : 'Save to a collection',
        visualDensity: VisualDensity.compact,
        onPressed: () async {
          final count = await showSaveStockSheet(context, symbol);
          if (count != null && context.mounted) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(
                content: Text(
                  count == 0
                      ? '$symbol removed from all collections'
                      : '$symbol saved in $count ${count == 1 ? 'collection' : 'collections'}',
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        },
        icon: Icon(
          isSaved ? Icons.bookmark_added_rounded : Icons.bookmark_add_outlined,
          size: 20,
          color: isSaved ? const Color(0xFF2FC795) : null,
        ),
      ),
    );
  }
}
