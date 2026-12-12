import 'package:intl/intl.dart';

class Fmt {
  const Fmt._();

  static String money(
    double value,
    String symbol, {
    bool signed = false,
    bool decimals = true,
  }) {
    final formatter = NumberFormat(decimals ? '#,##0.00' : '#,##0');
    final body = '$symbol${formatter.format(value.abs())}';
    if (value < 0) return '-$body';
    if (signed && value > 0) return '+$body';
    return body;
  }

  static String compact(double value) => NumberFormat.compact().format(value);

  static String dateTime(DateTime d) => DateFormat('MMM d, h:mm a').format(d);

  static String monthShort(DateTime d) => DateFormat('MMM yyyy').format(d);

  static String monthFull(DateTime d) => DateFormat('MMMM yyyy').format(d);

  static String dayMonth(DateTime d) => DateFormat('MMM d').format(d);

  static String formDate(DateTime d, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final sameDay = d.year == n.year && d.month == n.month && d.day == n.day;
    if (sameDay) return 'Today, ${DateFormat('MMM d').format(d)}';
    return DateFormat('EEE, MMM d, y').format(d);
  }
}
