import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection.dart';
import 'core/utils/formatters.dart';
import 'features/holdings/bloc/portfolio_bloc.dart';
import 'features/holdings/pages/holdings_page.dart';
import 'features/market/bloc/market_bloc.dart';
import 'features/market/pages/market_page.dart';
import 'features/trading/pages/orders_page.dart';
import 'features/trading/pages/trading_ticket_page.dart';
import 'features/watchlist/bloc/watchlist_bloc.dart';
import 'features/watchlist/pages/watchlist_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await AppDependencies.create();
  runApp(TradingApp(dependencies: dependencies));
}

class TradingApp extends StatelessWidget {
  const TradingApp({required this.dependencies, super.key});

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF18A879);
    const background = Color(0xFF090B0D);
    const surface = Color(0xFF111416);
    const outline = Color(0xFF292D30);
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => MarketBloc(dependencies.marketRepository)),
        BlocProvider(
          create: (_) => WatchlistBloc(dependencies.watchlistRepository),
        ),
        BlocProvider(
          create: (_) => PortfolioBloc(dependencies.tradingRepository),
        ),
      ],
      child: MaterialApp(
        title: 'MarketMate',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: green,
            primary: green,
            brightness: Brightness.dark,
            surface: background,
          ),
          scaffoldBackgroundColor: background,
          appBarTheme: const AppBarTheme(
            backgroundColor: background,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: false,
            titleTextStyle: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          cardTheme: CardThemeData(
            color: surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: outline),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: green, width: 1.5),
            ),
            hintStyle: const TextStyle(color: Color(0xFF737C80)),
            suffixStyle: const TextStyle(color: Color(0xFF9AA1A5)),
          ),
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: surface,
            modalBackgroundColor: surface,
          ),
          dialogTheme: const DialogThemeData(backgroundColor: surface),
          dividerTheme: const DividerThemeData(color: outline),
          navigationBarTheme: const NavigationBarThemeData(
            backgroundColor: Color(0xFF0D0F11),
            indicatorColor: Color(0xFF17352B),
          ),
        ),
        home: const _NavigateTabs(),
      ),
    );
  }
}

class _NavigateTabs extends StatefulWidget {
  const _NavigateTabs();

  @override
  State<_NavigateTabs> createState() => _NavigateTabsState();
}

class _NavigateTabsState extends State<_NavigateTabs> {
  int _index = 0;
  static const _titles = ['Market', 'Watchlist', 'Holdings', 'Orders'];
  static const _pages = [
    MarketPage(),
    WatchlistPage(),
    HoldingsPage(),
    OrdersPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.show_chart_rounded, color: Color(0xFF2FC795)),
            const SizedBox(width: 7),
            Text(_titles[_index]),
          ],
        ),
        actions: [
          BlocSelector<PortfolioBloc, PortfolioState, int>(
            selector: (state) => state.balancePaise,
            builder: (context, balance) => Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF17201D),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    formatRupees(balance),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF8EE0BE),
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Buy or sell RELIANCE',
            onPressed: () => openTradingTicket(context, 'RELIANCE'),
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.trending_up_outlined),
            selectedIcon: Icon(Icons.trending_up),
            label: 'Market',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmarks_outlined),
            selectedIcon: Icon(Icons.bookmarks),
            label: 'Watchlist',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Holdings',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
        ],
      ),
    );
  }
}
