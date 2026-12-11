import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/formatters.dart';
import '../../../domain/entities/trade_order.dart';
import '../../holdings/bloc/portfolio_bloc.dart';
import '../../market/bloc/market_bloc.dart';
import '../../market/bloc/market_state.dart';

void openTradingTicket(
  BuildContext context,
  String symbol, {
  String initialSide = 'BUY',
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          TradingTicketPage(symbol: symbol, initialSide: initialSide),
    ),
  );
}

class TradingTicketPage extends StatefulWidget {
  const TradingTicketPage({
    required this.symbol,
    this.initialSide = 'BUY',
    super.key,
  });

  final String symbol;
  final String initialSide;

  @override
  State<TradingTicketPage> createState() => _TradingTicketPageState();
}

class _TradingTicketPageState extends State<TradingTicketPage> {
  final _quantityController = TextEditingController(text: '1');
  String _side = 'BUY';

  @override
  void initState() {
    super.initState();
    _side = widget.initialSide;
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _ticketTheme,
      child: BlocListener<PortfolioBloc, PortfolioState>(
        listenWhen: (previous, current) =>
            previous.completedOrder?.id != current.completedOrder?.id &&
            current.completedOrder != null,
        listener: (context, state) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) =>
                  OrderConfirmationPage(order: state.completedOrder!),
            ),
          );
        },
        child: Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.symbol, style: const TextStyle(fontSize: 17)),
                const Text(
                  'NSE · simulated order',
                  style: TextStyle(fontSize: 11, color: Color(0xFF9AA1A5)),
                ),
              ],
            ),
          ),
          body: BlocBuilder<MarketBloc, MarketState>(
            builder: (context, market) {
              final quote = market.quotes[widget.symbol];
              if (quote == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return BlocBuilder<PortfolioBloc, PortfolioState>(
                builder: (context, portfolio) {
                  final quantity = int.tryParse(_quantityController.text) ?? 0;
                  final orderValue = quantity * quote.pricePaise;
                  final matchingHoldings = portfolio.holdings.where(
                    (holding) => holding.symbol == widget.symbol,
                  );
                  final heldQuantity = matchingHoldings.isEmpty
                      ? 0
                      : matchingHoldings.first.quantity;
                  final validation = _validationMessage(
                    quantity: quantity,
                    orderValue: orderValue,
                    balance: portfolio.balancePaise,
                    heldQuantity: heldQuantity,
                  );
                  final canSubmit =
                      validation == null &&
                      !portfolio.isSubmitting &&
                      !portfolio.isLoading;
                  return Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Qty NSE',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 140,
                                  child: TextField(
                                    controller: _quantityController,
                                    textAlign: TextAlign.end,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    maxLength: 9,
                                    decoration: const InputDecoration(
                                      counterText: '',
                                      hintText: '0',
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 13,
                                      ),
                                    ),
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _MarketOrderType(),
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.all(17),
                              decoration: BoxDecoration(
                                color: const Color(0xFF111416),
                                border: Border.all(
                                  color: const Color(0xFF292D30),
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  _ValueRow(
                                    label: 'Estimated order value',
                                    value: formatRupees(orderValue),
                                    strong: true,
                                  ),
                                  const SizedBox(height: 14),
                                  _ValueRow(
                                    label: 'Current LTP',
                                    value: formatRupees(quote.pricePaise),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 15),
                            const Text(
                              'Your order executes at the latest market price when you confirm.',
                              style: TextStyle(
                                color: Color(0xFF838B8F),
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _OrderFooter(
                        side: _side,
                        symbol: widget.symbol,
                        balancePaise: portfolio.balancePaise,
                        heldQuantity: heldQuantity,
                        validation: validation,
                        error: portfolio.error,
                        isSubmitting: portfolio.isSubmitting,
                        canSubmit: canSubmit,
                        onSubmit: () => context.read<PortfolioBloc>().add(
                          PlaceTrade(
                            symbol: widget.symbol,
                            side: _side,
                            quantity: quantity,
                            pricePaise: quote.pricePaise,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  String? _validationMessage({
    required int quantity,
    required int orderValue,
    required int balance,
    required int heldQuantity,
  }) {
    if (quantity < 1) return 'Enter a quantity greater than zero.';
    if (_side == 'BUY' && orderValue > balance) {
      return 'Order value exceeds your available balance.';
    }
    if (_side == 'SELL' && quantity > heldQuantity) {
      return 'You have only $heldQuantity ${heldQuantity == 1 ? 'share' : 'shares'} available to sell.';
    }
    return null;
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({
    required this.label,
    required this.value,
    this.strong = false,
  });
  final String label;
  final String value;
  final bool strong;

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
          fontSize: strong ? 16 : 13,
          fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
    ],
  );
}

class _MarketOrderType extends StatelessWidget {
  const _MarketOrderType();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
    decoration: BoxDecoration(
      color: const Color(0xFF111416),
      border: Border.all(color: const Color(0xFF292D30)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Row(
      children: [
        Expanded(
          child: Text(
            'Price type',
            style: TextStyle(color: Color(0xFFB7BEC1), fontSize: 13),
          ),
        ),
        Text(
          'Market',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        SizedBox(width: 7),
        Icon(Icons.expand_more_rounded, color: Color(0xFF9AA1A5), size: 19),
      ],
    ),
  );
}

class _OrderFooter extends StatelessWidget {
  const _OrderFooter({
    required this.side,
    required this.symbol,
    required this.balancePaise,
    required this.heldQuantity,
    required this.validation,
    required this.error,
    required this.isSubmitting,
    required this.canSubmit,
    required this.onSubmit,
  });

  final String side;
  final String symbol;
  final int balancePaise;
  final int heldQuantity;
  final String? validation;
  final String? error;
  final bool isSubmitting;
  final bool canSubmit;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final buy = side == 'BUY';
    final message = error ?? validation;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 13, 20, 12),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0F11),
        border: Border(top: BorderSide(color: Color(0xFF292D30))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF291812),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFFF9C7D),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Balance: ${formatRupees(balancePaise)}',
                    style: const TextStyle(
                      color: Color(0xFF9AA1A5),
                      fontSize: 12,
                    ),
                  ),
                ),
                if (!buy)
                  Text(
                    'Available: $heldQuantity',
                    style: const TextStyle(
                      color: Color(0xFF9AA1A5),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: canSubmit ? onSubmit : null,
                style: FilledButton.styleFrom(
                  backgroundColor: buy
                      ? const Color(0xFF18A879)
                      : const Color(0xFFED634F),
                  disabledBackgroundColor: const Color(0xFF202427),
                  foregroundColor: Colors.white,
                  disabledForegroundColor: const Color(0xFF737C80),
                ),
                child: isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        '${buy ? 'Buy' : 'Sell'} $symbol',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final _ticketTheme = ThemeData(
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
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFF111416),
    hintStyle: const TextStyle(color: Color(0xFF737C80)),
    suffixStyle: const TextStyle(color: Color(0xFF9AA1A5)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF454B4F)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFF18A879), width: 1.5),
    ),
  ),
);

class OrderConfirmationPage extends StatelessWidget {
  const OrderConfirmationPage({required this.order, super.key});

  final TradeOrder order;

  @override
  Widget build(BuildContext context) {
    final bought = order.side == 'BUY';
    return Theme(
      data: _ticketTheme,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Order complete'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: const Color(0xFF17201D),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: bought
                          ? const Color(0xFF18A879)
                          : const Color(0xFFED634F),
                    ),
                  ),
                  child: Icon(
                    bought ? Icons.check_rounded : Icons.done_all_rounded,
                    size: 38,
                    color: bought
                        ? const Color(0xFF2FC795)
                        : const Color(0xFFFF725E),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  '${order.side == 'BUY' ? 'Buy' : 'Sell'} order placed',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${order.quantity} ${order.symbol} at ${formatRupees(order.pricePaise)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFB7BEC1)),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111416),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF292D30)),
                  ),
                  child: _ValueRow(
                    label: 'Total executed value',
                    value: formatRupees(order.totalPaise),
                    strong: true,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: () =>
                        Navigator.of(context)
                          ..popUntil((route) => route.isFirst),
                    child: const Text('Back to markets'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
