String formatRupees(int paise, {bool showSign = false}) {
  final absolute = paise.abs();
  final rupees = absolute ~/ 100;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  final digits = rupees.toString();
  final firstGroupLength = digits.length <= 3
      ? digits.length
      : (digits.length - 3) % 2 == 0
      ? 2
      : 1;
  final grouped = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 &&
        (index == firstGroupLength ||
            (index <= digits.length - 3 &&
                index > firstGroupLength &&
                (index - firstGroupLength) % 2 == 0))) {
      grouped.write(',');
    }
    grouped.write(digits[index]);
  }
  final sign = paise < 0
      ? '-'
      : showSign && paise > 0
      ? '+'
      : '';
  return '$sign₹$grouped.$fraction';
}

String formatPercent(double value, {bool showSign = false}) {
  final sign = showSign && value > 0 ? '+' : '';
  return '$sign${value.toStringAsFixed(2)}%';
}
