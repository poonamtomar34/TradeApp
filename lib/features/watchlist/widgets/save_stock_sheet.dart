import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/stock.dart';
import '../bloc/watchlist_bloc.dart';
import '../bloc/watchlist_event.dart';
import '../bloc/watchlist_state.dart';

Future<int?> showSaveStockSheet(BuildContext context, String symbol) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _SaveStockSheet(symbol: symbol),
  );
}

class _SaveStockSheet extends StatefulWidget {
  const _SaveStockSheet({required this.symbol});

  final String symbol;

  @override
  State<_SaveStockSheet> createState() => _SaveStockSheetState();
}

class _SaveStockSheetState extends State<_SaveStockSheet> {
  final Set<int> _selectedIds = {};
  final Set<int> _knownIds = {};
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<WatchlistBloc>().state;
    if (!state.isLoading) {
      _selectedIds.addAll(
        state.watchlists
            .where((list) => list.symbols.contains(widget.symbol))
            .map((list) => list.id),
      );
      _knownIds.addAll(state.watchlists.map((list) => list.id));
      _initialized = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = Stock.bySymbol(widget.symbol);
    final maxHeight = MediaQuery.sizeOf(context).height * .76;
    return SafeArea(
      child: SizedBox(
        height: maxHeight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Save ${stock.symbol}',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Choose one or more collections',
                style: const TextStyle(color: Color(0xFF9AA1A5), fontSize: 13),
              ),
              const SizedBox(height: 14),
              BlocConsumer<WatchlistBloc, WatchlistState>(
                listenWhen: (previous, current) => !current.isLoading,
                listener: (context, state) {
                  final currentIds = state.watchlists
                      .map((list) => list.id)
                      .toSet();
                  setState(() {
                    if (!_initialized) {
                      _selectedIds.addAll(
                        state.watchlists
                            .where(
                              (list) => list.symbols.contains(widget.symbol),
                            )
                            .map((list) => list.id),
                      );
                      _initialized = true;
                    } else {
                      _selectedIds.addAll(currentIds.difference(_knownIds));
                    }
                    _knownIds
                      ..clear()
                      ..addAll(currentIds);
                  });
                },
                builder: (context, state) {
                  if (state.isLoading) {
                    return const Expanded(
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (state.watchlists.isEmpty) {
                    return const Expanded(
                      child: Center(
                        child: Text('Create a collection to save this stock.'),
                      ),
                    );
                  }
                  return Expanded(
                    child: ListView(
                      children: [
                        if (state.error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              state.error!,
                              style: const TextStyle(color: Color(0xFFD84343)),
                            ),
                          ),
                        for (final list in state.watchlists)
                          CheckboxListTile(
                            value: _selectedIds.contains(list.id),
                            onChanged: (selected) {
                              setState(() {
                                if (selected == true) {
                                  _selectedIds.add(list.id);
                                } else {
                                  _selectedIds.remove(list.id);
                                }
                              });
                            },
                            title: Text(
                              list.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${list.symbols.length} ${list.symbols.length == 1 ? 'stock' : 'stocks'}'
                              '${list.symbols.contains(widget.symbol) ? ' · already saved' : ''}',
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                            contentPadding: EdgeInsets.zero,
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _createCollection,
                icon: const Icon(Icons.create_new_folder_outlined),
                label: const Text('Create a new collection'),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _initialized ? _save : null,
                  child: Text(
                    'Save to ${_selectedIds.length} ${_selectedIds.length == 1 ? 'collection' : 'collections'}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _save() {
    final state = context.read<WatchlistBloc>().state;
    for (final list in state.watchlists) {
      final containsStock = list.symbols.contains(widget.symbol);
      final shouldContainStock = _selectedIds.contains(list.id);
      if (shouldContainStock && !containsStock) {
        context.read<WatchlistBloc>().add(
          AddStockToWatchlist(list.id, widget.symbol),
        );
      } else if (!shouldContainStock && containsStock) {
        context.read<WatchlistBloc>().add(
          RemoveStockFromWatchlist(list.id, widget.symbol),
        );
      }
    }
    Navigator.pop(context, _selectedIds.length);
  }

  Future<void> _createCollection() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New collection'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(hintText: 'e.g. Long-term picks'),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || !mounted) return;
    context.read<WatchlistBloc>().add(CreateWatchlist(name));
  }
}
