import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/formatters.dart';
import '../../../domain/entities/market_quote.dart';
import '../../../domain/entities/stock.dart';
import '../../market/bloc/market_bloc.dart';
import '../../market/bloc/market_state.dart';
import '../../trading/pages/trading_ticket_page.dart';
import '../../watchlist/widgets/stock_save_button.dart';

void openStockDetail(BuildContext context, String symbol) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => StockDetailPage(symbol: symbol)),
  );
}

class StockDetailPage extends StatefulWidget {
  const StockDetailPage({required this.symbol, super.key});

  final String symbol;

  @override
  State<StockDetailPage> createState() => _StockDetailPageState();
}

class _StockDetailPageState extends State<StockDetailPage> {
  static const _periods = ['1D', '1W', '1M', '3M', '1Y', 'ALL'];
  int _selectedPeriod = 0;

  @override
  Widget build(BuildContext context) {
    final stock = Stock.bySymbol(widget.symbol);
    return Theme(
      data: _detailTheme,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stock.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${stock.symbol} · SIMULATED MARKET',
                style: const TextStyle(fontSize: 11, color: Color(0xFF9AA1A5)),
              ),
            ],
          ),
          actions: [StockSaveButton(symbol: widget.symbol)],
        ),
        body: BlocSelector<MarketBloc, MarketState, MarketQuote?>(
          selector: (state) => state.quotes[widget.symbol],
          builder: (context, quote) {
            if (quote == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final positive = quote.changePaise >= 0;
            final accent = positive
                ? const Color(0xFF2FC795)
                : const Color(0xFFFF725E);
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
                    children: [
                      Text(
                        quote.stock.symbol,
                        style: const TextStyle(
                          color: Color(0xFF9AA1A5),
                          fontSize: 12,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatRupees(quote.pricePaise),
                        style: const TextStyle(
                          fontSize: 34,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            positive
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            color: accent,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${formatRupees(quote.changePaise, showSign: true)} '
                            '(${formatPercent(quote.changePercent, showSign: true)})',
                            style: TextStyle(
                              color: accent,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 7),
                          const Text(
                            'today',
                            style: TextStyle(
                              color: Color(0xFF9AA1A5),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'Illustrative chart · prices are simulated',
                        style: TextStyle(
                          color: Color(0xFF777F84),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 220,
                        child: CustomPaint(
                          painter: _PriceChartPainter(
                            symbol: widget.symbol,
                            changePercent: quote.changePercent,
                            period: _selectedPeriod,
                            color: accent,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var index = 0; index < _periods.length; index++)
                            _PeriodButton(
                              label: _periods[index],
                              selected: index == _selectedPeriod,
                              onTap: () =>
                                  setState(() => _selectedPeriod = index),
                            ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const Divider(color: Color(0xFF292D30)),
                      const SizedBox(height: 18),
                      const Text(
                        'Market snapshot',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 15),
                      _DetailRow(
                        label: 'Previous close',
                        value: formatRupees(quote.previousClosePaise),
                      ),
                      const SizedBox(height: 13),
                      _DetailRow(
                        label: 'Day change',
                        value: formatRupees(quote.changePaise, showSign: true),
                        valueColor: accent,
                      ),
                      const SizedBox(height: 13),
                      _DetailRow(
                        label: 'Last update',
                        value:
                            '${quote.updatedAt.hour.toString().padLeft(2, '0')}:'
                            '${quote.updatedAt.minute.toString().padLeft(2, '0')}:'
                            '${quote.updatedAt.second.toString().padLeft(2, '0')}',
                      ),
                      const SizedBox(height: 26),
                      const Text(
                        'About this stock',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${stock.name} (${stock.symbol}) is part of this app’s '
                        'simulated Indian market universe. All displayed prices '
                        'are generated locally for demonstration.',
                        style: const TextStyle(
                          color: Color(0xFFB7BEC1),
                          height: 1.5,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                _TradeActions(symbol: widget.symbol),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TradeActions extends StatelessWidget {
  const _TradeActions({required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0F11),
        border: Border(top: BorderSide(color: Color(0xFF292D30))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () =>
                    openTradingTicket(context, symbol, initialSide: 'SELL'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFFF725E),
                  side: const BorderSide(color: Color(0xFF454B4F)),
                  minimumSize: const Size.fromHeight(52),
                ),
                child: const Text(
                  'Sell',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () =>
                    openTradingTicket(context, symbol, initialSide: 'BUY'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF18A879),
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                ),
                child: const Text(
                  'Buy',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodButton extends StatelessWidget {
  const _PeriodButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF252A2D) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: selected ? Border.all(color: const Color(0xFF687176)) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF9AA1A5),
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: const TextStyle(color: Color(0xFF9AA1A5), fontSize: 13),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          color: valueColor ?? Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _PriceChartPainter extends CustomPainter {
  const _PriceChartPainter({
    required this.symbol,
    required this.changePercent,
    required this.period,
    required this.color,
  });

  final String symbol;
  final double changePercent;
  final int period;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFF252A2D)
      ..strokeWidth = 1;
    for (var row = 1; row < 4; row++) {
      final y = size.height * row / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final seed = symbol.codeUnits.fold<int>(0, (total, unit) => total + unit);
    final count = 76;
    final trend = changePercent.clamp(-8, 8).toDouble() / 100;
    final amplitude = .09 + period * .012;
    final points = <Offset>[];
    for (var index = 0; index < count; index++) {
      final progress = index / (count - 1);
      final wave =
          math.sin((index + seed) * .63) * amplitude * .38 +
          math.sin((index + seed) * .17) * amplitude;
      final jitter = math.sin((index + seed) * 1.91) * amplitude * .18;
      final vertical = (.52 - wave - jitter - trend * progress)
          .clamp(.12, .88)
          .toDouble();
      points.add(Offset(progress * size.width, vertical * size.height));
    }

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      line.lineTo(points[index].dx, points[index].dy);
    }
    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: .18), color.withValues(alpha: 0)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(fill, fillPaint);
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PriceChartPainter oldDelegate) =>
      oldDelegate.symbol != symbol ||
      oldDelegate.changePercent != changePercent ||
      oldDelegate.period != period ||
      oldDelegate.color != color;
}

final _detailTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF18A879),
    brightness: Brightness.dark,
    surface: const Color(0xFF111416),
  ),
  scaffoldBackgroundColor: const Color(0xFF090B0D),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF090B0D),
    foregroundColor: Colors.white,
    elevation: 0,
  ),
);
