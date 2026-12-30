import 'package:intl/intl.dart';

abstract final class MoneyFormatter {
  static final NumberFormat _rupees = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static String fromPaise(int paise) => _rupees.format(paise / 100);

  static String fromPaiseWithoutSymbol(int paise) =>
      _rupees.format(paise / 100).replaceFirst('₹', '');
}
