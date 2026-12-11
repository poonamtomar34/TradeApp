import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/stock_quote_tile.dart';
import '../../../domain/entities/stock.dart';
import '../bloc/watchlist_bloc.dart';
import '../bloc/watchlist_event.dart';
import '../bloc/watchlist_state.dart';
import '../../market/pages/stock_detail_page.dart';

class WatchlistPage extends StatefulWidget {
  const WatchlistPage({super.key});

  @override
  State<WatchlistPage> createState() => _WatchlistPageState();
}

class _WatchlistPageState extends State<WatchlistPage> {
  int? _selectedId;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WatchlistBloc, WatchlistState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.error != null) {
          return _ErrorPanel(message: state.error!);
        }
        if (state.watchlists.isEmpty) {
          return _EmptyWatchlists(onCreate: () => _editWatchlist(context));
        }
        final selected = state.watchlists.firstWhere(
          (list) => list.id == _selectedId,
          orElse: () => state.watchlists.first,
        );
        if (_selectedId != selected.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedId = selected.id);
          });
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111416),
                        border: Border.all(color: const Color(0xFF292D30)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: selected.id,
                          isExpanded: true,
                          items: [
                            for (final list in state.watchlists)
                              DropdownMenuItem(
                                value: list.id,
                                child: Text(
                                  list.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (id) => setState(() => _selectedId = id),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Rename watchlist',
                    onPressed: () => _editWatchlist(
                      context,
                      id: selected.id,
                      initialName: selected.name,
                    ),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Watchlist options',
                    onSelected: (action) {
                      if (action == 'delete') {
                        _confirmDelete(context, selected.id);
                      }
                      if (action == 'new') {
                        _editWatchlist(context);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'new',
                        child: Text('Create watchlist'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete watchlist'),
                      ),
                    ],
                    icon: const Icon(Icons.more_horiz),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  Text(
                    '${selected.symbols.length} stocks',
                    style: const TextStyle(
                      color: Color(0xFF9AA1A5),
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () =>
                        _pickStock(context, selected.id, selected.symbols),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add stocks'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: selected.symbols.isEmpty
                  ? _EmptyWatchlist(
                      onAdd: () =>
                          _pickStock(context, selected.id, selected.symbols),
                    )
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      buildDefaultDragHandles: false,
                      itemCount: selected.symbols.length,
                      onReorderItem: (oldIndex, newIndex) {
                        final symbols = [...selected.symbols];
                        final symbol = symbols.removeAt(oldIndex);
                        symbols.insert(newIndex, symbol);
                        context.read<WatchlistBloc>().add(
                          ReorderWatchlistStocks(selected.id, symbols),
                        );
                      },
                      itemBuilder: (context, index) {
                        final symbol = selected.symbols[index];
                        final item = Card(
                          margin: const EdgeInsets.fromLTRB(16, 3, 16, 5),
                          clipBehavior: Clip.antiAlias,
                          child: StockQuoteTile(
                            symbol: symbol,
                            onTap: () => openStockDetail(context, symbol),
                            trailing: IconButton(
                              tooltip: 'Remove $symbol',
                              onPressed: () =>
                                  context.read<WatchlistBloc>().add(
                                    RemoveStockFromWatchlist(
                                      selected.id,
                                      symbol,
                                    ),
                                  ),
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ),
                        );
                        if (kIsWeb ||
                            defaultTargetPlatform == TargetPlatform.windows ||
                            defaultTargetPlatform == TargetPlatform.linux ||
                            defaultTargetPlatform == TargetPlatform.macOS) {
                          return ReorderableDragStartListener(
                            key: ValueKey(symbol),
                            index: index,
                            child: item,
                          );
                        }
                        return ReorderableDelayedDragStartListener(
                          key: ValueKey(symbol),
                          index: index,
                          child: item,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editWatchlist(
    BuildContext context, {
    int? id,
    String initialName = '',
  }) async {
    final controller = TextEditingController(text: initialName);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(id == null ? 'Create watchlist' : 'Rename watchlist'),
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
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || !context.mounted) return;
    final bloc = context.read<WatchlistBloc>();
    if (id == null) {
      bloc.add(CreateWatchlist(name));
    } else {
      bloc.add(RenameWatchlist(id, name));
    }
  }

  Future<void> _confirmDelete(BuildContext context, int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete watchlist?'),
        content: const Text('This removes the list and its saved stocks.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<WatchlistBloc>().add(DeleteWatchlist(id));
    }
  }

  Future<void> _pickStock(
    BuildContext context,
    int watchlistId,
    List<String> existing,
  ) async {
    final stock = await showModalBottomSheet<Stock>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const Text(
              'Add a stock',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (final item in Stock.all.where(
              (stock) => !existing.contains(stock.symbol),
            ))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  item.symbol,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(item.name),
                trailing: const Icon(Icons.add_circle_outline),
                onTap: () => Navigator.pop(sheetContext, item),
              ),
            if (Stock.all.every((stock) => existing.contains(stock.symbol)))
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'All available stocks are already in this watchlist.',
                ),
              ),
          ],
        ),
      ),
    );
    if (stock != null && context.mounted) {
      context.read<WatchlistBloc>().add(
        AddStockToWatchlist(watchlistId, stock.symbol),
      );
    }
  }
}

class _EmptyWatchlist extends StatelessWidget {
  const _EmptyWatchlist({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.playlist_add, size: 44, color: Color(0xFF779287)),
          const SizedBox(height: 12),
          const Text(
            'Your watchlist is empty',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          const Text(
            'Add stocks to keep an eye on their live prices.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Add stocks'),
          ),
        ],
      ),
    ),
  );
}

class _EmptyWatchlists extends StatelessWidget {
  const _EmptyWatchlists({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.bookmarks_outlined, size: 44),
        const SizedBox(height: 12),
        const Text('No watchlists yet'),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onCreate,
          child: const Text('Create watchlist'),
        ),
      ],
    ),
  );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: Text(message)),
  );
}
