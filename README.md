# MarketMate

MarketMate is a Flutter trading simulator with a dark interface, local SQLite
storage, BLoC state management, and a continuously updating mock price feed.
It does not connect to a real exchange, broker, or market-data service.

## Run the app

Install the stable Flutter SDK, open a terminal in the project directory, and
run:

```sh
flutter pub get
flutter run
```

Flutter will list available devices. Select a connected phone, desktop target,
or Chrome/Edge browser. No backend, account, or separate database setup is
required.

For Chrome, use a fixed port so the browser uses the same local database origin
after each restart:

```sh
flutter run -d chrome --web-port 8765
```

Keep using that command and port when restarting the web app. Browser storage is
scoped to the site origin (including its port), so a different port appears to
be a different browser database. Native desktop and mobile apps use their
platform's persistent SQLite file.

The app uses SQLite on Android, iOS, Windows, Linux, and macOS. Windows and
Linux use SQLite FFI. Chrome and Edge use SQLite compiled to WebAssembly, with
browser persistence backed by IndexedDB. The required web assets are included
in `web/`.

Run the automated tests with:

```sh
flutter test
```

## What the app does

- **Market:** displays ten simulated stocks with live prices and daily changes.
  Tap a stock to see its detail screen and simulated chart.
- **Watchlists:** create, rename, and delete collections; add, remove, and
  reorder stocks. A stock can be saved to multiple collections.
- **Buy/Sell ticket:** place simulated whole-share market orders using the
  latest displayed price. Buys check the wallet balance; sells check the
  quantity held.
- **Holdings:** see quantities, average cost, live value, profit/loss, and
  portfolio totals. Sort by profit/loss, symbol, or value.
- **Orders:** review persisted simulated order history.

The demo wallet starts with ₹10,00,000. Watchlists, wallet balance, holdings,
and orders persist across app restarts. Simulated live prices are held in memory
and restart from their starting prices when the app launches again. In Chrome,
saved data remains available when the app is opened again at the same origin;
use the fixed-port command above for repeatable local development.

## Architecture overview

The app is organized into four layers:

```text
Screens and widgets
        ↓ send events / display state
BLoCs
        ↓ call repository interfaces
Repositories
        ↓
Data sources: SQLite or mock market feed
```

- **Screens and widgets** display information, respond to taps, and send user
  actions to BLoCs.
- **BLoCs** handle those actions and publish updated state for the UI.
- **Repository interfaces** describe the data operations the app needs.
- **Repository implementations** connect those interfaces to data sources.
- **Data sources** provide the actual data: SQLite for saved data and the mock
  feed for changing prices.

The project has domain entities and repository interfaces, but no separate
use-case layer. BLoCs call repository interfaces directly.

### Startup

`main()` in [`lib/main.dart`](lib/main.dart) initializes Flutter, asks
`AppDependencies` to prepare the database and repositories, then starts the
widget tree. `TradingApp` provides `MarketBloc`, `WatchlistBloc`, and
`PortfolioBloc` to the screens. The navigation shell displays the Market,
Watchlist, Holdings, and Orders tabs.

`AppDependencies` is defined in
[`lib/core/di/injection.dart`](lib/core/di/injection.dart). It creates the
SQLite data source and the repository implementations, and configures the mock
price feed.

### Live price flow

The local feed in
[`lib/data/datasources/mock_market_data_source.dart`](lib/data/datasources/mock_market_data_source.dart)
generates a small price movement for each stock every second. It sends each
updated quote through a stream:

```text
MockMarketDataSource
  → MarketRepositoryImpl
  → MarketBloc
  → widgets displaying that stock
```

`MarketBloc` keeps the latest quote for every stock. Widgets such as
[`StockQuoteTile`](lib/core/widgets/stock_quote_tile.dart) select only the
quote for their own stock, so a change to one quote does not require every
stock row to rebuild. Updated rows briefly flash green or red depending on the
direction of the price movement.

The default feed rate is one tick per second per stock. To stress-test the UI,
change `ticksPerSecondPerStock` in
[`lib/core/di/injection.dart`](lib/core/di/injection.dart) to `5`.

### Saving watchlists and trading data

The SQLite database is opened and configured in
[`lib/core/database/app_database.dart`](lib/core/database/app_database.dart).
The database contains tables for watchlists, watchlist membership, holdings,
orders, and app settings such as the wallet balance.

[`SqliteDataSource`](lib/data/datasources/sqlite_data_source.dart) performs the
database reads and writes. Repository implementations pass requests from
BLoCs to that data source. For example, adding a stock follows this path:

```text
WatchlistPage
  → sends an event to WatchlistBloc
  → WatchlistBloc calls WatchlistRepository
  → WatchlistRepositoryImpl calls SqliteDataSource
  → SQLite saves the change
  → WatchlistBloc reloads the lists
  → the screen displays the updated state
```

### Placing an order

The order ticket reads the latest quote from `MarketBloc` and balance/holdings
from `PortfolioBloc`. When the user submits:

```text
TradingTicketPage
  → sends PlaceTrade to PortfolioBloc
  → TradingRepositoryImpl
  → SqliteDataSource.executeOrder
  → SQLite transaction updates balance, holding, and order history
  → PortfolioBloc refreshes portfolio state
  → order confirmation is shown
```

The database performs the order updates in a transaction, making them an
all-or-nothing operation. A failed balance or quantity check does not leave
part of an order applied.

Money is stored and calculated as integer paise to avoid decimal rounding
errors. The mock feed is the single source of prices for the market,
watchlists, tickets, and holdings.

## Screen guide

| Screen | Purpose | Main code |
|---|---|---|
| Market | Live simulated prices; opens stock details and collection picker | [`market_page.dart`](lib/features/market/pages/market_page.dart) |
| Stock detail | Live quote, illustrative chart, market snapshot, Buy/Sell entry points | [`stock_detail_page.dart`](lib/features/market/pages/stock_detail_page.dart) |
| Watchlist | Create/manage collections, add/remove/reorder stocks | [`watchlist_page.dart`](lib/features/watchlist/pages/watchlist_page.dart) |
| Save stock sheet | Save one stock to one or more collections | [`save_stock_sheet.dart`](lib/features/watchlist/widgets/save_stock_sheet.dart) |
| Buy/Sell ticket | Enter quantity, view estimated value, validate and submit an order | [`trading_ticket_page.dart`](lib/features/trading/pages/trading_ticket_page.dart) |
| Order confirmation | Show the result of a successful order | [`trading_ticket_page.dart`](lib/features/trading/pages/trading_ticket_page.dart) |
| Holdings | Show live value/P&L and portfolio totals; open a ticket | [`holdings_page.dart`](lib/features/holdings/pages/holdings_page.dart) |
| Orders | Show saved completed order history | [`orders_page.dart`](lib/features/trading/pages/orders_page.dart) |

The chart on the stock detail screen is illustrative and generated locally; it
does not represent historical exchange data.

## Project layout

```text
lib/
├── core/       Database setup, dependency injection, formatters, shared widgets
├── data/       SQLite/mock data sources and repository implementations
├── domain/     Entities and repository interfaces
├── features/   Market, watchlist, holdings, and trading UI/BLoCs
└── main.dart   App startup, dependency providers, theme, and navigation tabs
```

## Walkthrough video checklist

For a short screen recording, show a live quote changing, create a watchlist,
save a stock to multiple collections, reorder or remove a stock, place a
simulated Buy or Sell order, inspect the updated holdings and order history,
and restart the app to demonstrate that saved data persists.

MarketMate is an educational simulator. It does not provide financial advice
or execute real trades.
