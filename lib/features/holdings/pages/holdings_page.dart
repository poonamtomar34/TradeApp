import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/formatters.dart';
import '../../../domain/entities/holding.dart';
import '../../../domain/entities/market_quote.dart';
import '../../market/bloc/market_bloc.dart';
import '../../market/bloc/market_state.dart';
import '../bloc/portfolio_bloc.dart';
import '../../trading/pages/trading_ticket_page.dart';

enum _HoldingSort { pnl, symbol, value }

class HoldingsPage extends StatefulWidget {
  const HoldingsPage({super.key});

  @override
  State<HoldingsPage> createState() => _HoldingsPageState();
}

class _HoldingsPageState extends State<HoldingsPage> {
  _HoldingSort _sort = _HoldingSort.pnl;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PortfolioBloc, PortfolioState>(
      builder: (context, portfolio) {
        if (portfolio.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (portfolio.error != null && portfolio.holdings.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(portfolio.error!),
            ),
          );
        }
        if (portfolio.holdings.isEmpty) {
          return const _EmptyHoldings();
        }
        return Column(
          children: [
            _PortfolioSummary(holdings: portfolio.holdings),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 19, 16, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Your investments',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  DropdownButton<_HoldingSort>(
                    value: _sort,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(
                        value: _HoldingSort.pnl,
                        child: Text('P&L'),
                      ),
                      DropdownMenuItem(
                        value: _HoldingSort.symbol,
                        child: Text('Symbol'),
                      ),
                      DropdownMenuItem(
                        value: _HoldingSort.value,
                        child: Text('Value'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _sort = value);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: BlocBuilder<MarketBloc, MarketState>(
                buildWhen: (previous, current) {
                  final before = _sortedSymbols(
                    portfolio.holdings,
                    _sort,
                    previous.quotes,
                  );
                  final after = _sortedSymbols(
                    portfolio.holdings,
                    _sort,
                    current.quotes,
                  );
                  if (before.length != after.length) return true;
                  for (var index = 0; index < before.length; index++) {
                    if (before[index] != after[index]) return true;
                  }
                  return false;
                },
                builder: (context, market) {
                  final sorted = _sortHoldings(
                    portfolio.holdings,
                    _sort,
                    market.quotes,
                  );
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                    itemCount: sorted.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 7),
                    itemBuilder: (context, index) => _HoldingCard(
                      holding: sorted[index],
                      onTap: () =>
                          openTradingTicket(context, sorted[index].symbol),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

List<Holding> _sortHoldings(
  List<Holding> holdings,
  _HoldingSort sort,
  Map<String, MarketQuote> quotes,
) {
  final result = [...holdings];
  result.sort((first, second) {
    switch (sort) {
      case _HoldingSort.symbol:
        return first.symbol.compareTo(second.symbol);
      case _HoldingSort.value:
        final firstValue =
            first.quantity * (quotes[first.symbol]?.pricePaise ?? 0);
        final secondValue =
            second.quantity * (quotes[second.symbol]?.pricePaise ?? 0);
        return secondValue.compareTo(firstValue);
      case _HoldingSort.pnl:
        final firstPnl =
            first.quantity *
            ((quotes[first.symbol]?.pricePaise ?? 0) - first.averagePricePaise);
        final secondPnl =
            second.quantity *
            ((quotes[second.symbol]?.pricePaise ?? 0) -
                second.averagePricePaise);
        return secondPnl.compareTo(firstPnl);
    }
  });
  return result;
}

List<String> _sortedSymbols(
  List<Holding> holdings,
  _HoldingSort sort,
  Map<String, MarketQuote> quotes,
) => _sortHoldings(
  holdings,
  sort,
  quotes,
).map((holding) => holding.symbol).toList();

class _PortfolioSummary extends StatelessWidget {
  const _PortfolioSummary({required this.holdings});
  final List<Holding> holdings;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MarketBloc, MarketState>(
      builder: (context, market) {
        final invested = holdings.fold<int>(
          0,
          (sum, holding) => sum + holding.investedPaise,
        );
        final current = holdings.fold<int>(
          0,
          (sum, holding) =>
              sum +
              holding.quantity * market.quotes[holding.symbol]!.pricePaise,
        );
        final pnl = current - invested;
        final pnlPercent = invested == 0 ? 0.0 : pnl * 100 / invested;
        final positive = pnl >= 0;
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF123C32),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'TOTAL P&L',
                style: TextStyle(
                  color: Color(0xFFC0D8CD),
                  fontSize: 11,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    formatRupees(pnl, showSign: true),
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      color: positive
                          ? const Color(0xFF8EE0A8)
                          : const Color(0xFFFFA09C),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '(${formatPercent(pnlPercent, showSign: true)})',
                    style: TextStyle(
                      fontSize: 12,
                      color: positive
                          ? const Color(0xFFB4E5C5)
                          : const Color(0xFFFFB8B4),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  _SummaryValue(
                    label: 'Invested',
                    value: formatRupees(invested),
                  ),
                  const Spacer(),
                  _SummaryValue(
                    label: 'Current value',
                    value: formatRupees(current),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(color: Color(0xFFC0D8CD), fontSize: 11),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    ],
  );
}

class _HoldingCard extends StatelessWidget {
  const _HoldingCard({required this.holding, required this.onTap});
  final Holding holding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketBloc, MarketState, MarketQuote?>(
      selector: (state) => state.quotes[holding.symbol],
      builder: (context, quote) {
        if (quote == null) return const SizedBox.shrink();
        final currentValue = holding.quantity * quote.pricePaise;
        final pnl = currentValue - holding.investedPaise;
        final percent = holding.investedPaise == 0
            ? 0.0
            : pnl * 100 / holding.investedPaise;
        final color = pnl >= 0
            ? const Color(0xFF2FC795)
            : const Color(0xFFFF725E);
        return Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          holding.symbol,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Text(
                        '${formatRupees(pnl, showSign: true)}  (${formatPercent(percent, showSign: true)})',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      _HoldingMetric(
                        label: 'Qty · Avg cost',
                        value:
                            '${holding.quantity} · ${formatRupees(holding.averagePricePaise)}',
                      ),
                      const Spacer(),
                      _HoldingMetric(
                        label: 'LTP · Value',
                        value:
                            '${formatRupees(quote.pricePaise)} · ${formatRupees(currentValue)}',
                        alignEnd: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HoldingMetric extends StatelessWidget {
  const _HoldingMetric({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });
  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: alignEnd
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 10, color: Color(0xFF9AA1A5)),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ],
  );
}

class _EmptyHoldings extends StatelessWidget {
  const _EmptyHoldings();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: Color(0xFF17201D),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              size: 32,
              color: Color(0xFF8EE0BE),
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'Your portfolio starts here',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Place a simulated buy order and your holdings will show up here.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
