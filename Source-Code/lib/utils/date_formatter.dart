import 'package:intl/intl.dart';

abstract final class DateFormatter {
  static final DateFormat _date = DateFormat('dd MMM yyyy');

  static String format(DateTime date) => _date.format(date.toLocal());
}
