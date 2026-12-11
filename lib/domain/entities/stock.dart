class Stock {
  const Stock({
    required this.symbol,
    required this.name,
    required this.initialPricePaise,
  });

  final String symbol;
  final String name;
  final int initialPricePaise;

  static const all = <Stock>[
    Stock(
      symbol: 'RELIANCE',
      name: 'Reliance Industries',
      initialPricePaise: 142_000,
    ),
    Stock(
      symbol: 'TCS',
      name: 'Tata Consultancy Services',
      initialPricePaise: 382_500,
    ),
    Stock(symbol: 'INFY', name: 'Infosys', initialPricePaise: 148_500),
    Stock(symbol: 'HDFCBANK', name: 'HDFC Bank', initialPricePaise: 167_500),
    Stock(symbol: 'ICICIBANK', name: 'ICICI Bank', initialPricePaise: 124_500),
    Stock(
      symbol: 'SBIN',
      name: 'State Bank of India',
      initialPricePaise: 78_500,
    ),
    Stock(symbol: 'ITC', name: 'ITC Limited', initialPricePaise: 44_500),
    Stock(symbol: 'LT', name: 'Larsen & Toubro', initialPricePaise: 354_500),
    Stock(
      symbol: 'BHARTIARTL',
      name: 'Bharti Airtel',
      initialPricePaise: 158_500,
    ),
    Stock(symbol: 'AXISBANK', name: 'Axis Bank', initialPricePaise: 112_500),
  ];

  static Stock bySymbol(String symbol) =>
      all.firstWhere((stock) => stock.symbol == symbol);
}
