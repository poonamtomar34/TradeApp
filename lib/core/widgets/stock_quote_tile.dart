import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/formatters.dart';
import '../../domain/entities/market_quote.dart';
import '../../domain/entities/stock.dart';
import '../../features/market/bloc/market_bloc.dart';
import '../../features/market/bloc/market_state.dart';

class StockQuoteTile extends StatefulWidget {
  const StockQuoteTile({
    required this.symbol,
    required this.onTap,
    this.trailing,
    this.showName = true,
    super.key,
  });

  final String symbol;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool showName;

  @override
  State<StockQuoteTile> createState() => _StockQuoteTileState();
}

class _StockQuoteTileState extends State<StockQuoteTile> {
  Timer? _flashTimer;
  int _flashDirection = 0;

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketBloc, MarketState, MarketQuote?>(
      selector: (state) => state.quotes[widget.symbol],
      builder: (context, quote) {
        if (quote == null) return const SizedBox.shrink();
        if (quote.direction != 0) {
          _flashTimer?.cancel();
          _flashDirection = quote.direction;
          _flashTimer = Timer(const Duration(milliseconds: 450), () {
            if (mounted) setState(() => _flashDirection = 0);
          });
        }
        final positive = quote.changePaise >= 0;
        final accent = positive
            ? const Color(0xFF2FC795)
            : const Color(0xFFFF725E);
        final flash = _flashDirection == 0
            ? Colors.transparent
            : _flashDirection > 0
            ? const Color(0x222FC795)
            : const Color(0x22FF725E);
        return Material(
          color: flash,
          child: InkWell(
            onTap: widget.onTap,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 320;
                final horizontalPadding = constraints.maxWidth < 120
                    ? 4.0
                    : compact
                    ? 12.0
                    : 18.0;
                final stockInfo = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.symbol,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .2,
                      ),
                    ),
                    if (widget.showName) ...[
                      const SizedBox(height: 3),
                      Text(
                        Stock.bySymbol(widget.symbol).name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                );
                final quoteInfo = Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatRupees(quote.pricePaise),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${formatRupees(quote.changePaise, showSign: true)}  '
                      '(${formatPercent(quote.changePercent, showSign: true)})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: accent, fontSize: 11),
                    ),
                  ],
                );
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontalPadding,
                    vertical: 13,
                  ),
                  child: compact
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(child: stockInfo),
                                if (widget.trailing != null) ...[
                                  const SizedBox(width: 8),
                                  widget.trailing!,
                                ],
                              ],
                            ),
                            const SizedBox(height: 8),
                            quoteInfo,
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: stockInfo),
                            quoteInfo,
                            if (widget.trailing != null) ...[
                              const SizedBox(width: 8),
                              widget.trailing!,
                            ],
                          ],
                        ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
