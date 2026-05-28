import 'package:intl/intl.dart';

class AppUtils {
  const AppUtils._();

  static String formatDateFromTimestamp(dynamic value) {
    final ts = value is num ? value.toInt() : int.tryParse('$value');
    if (ts == null || ts <= 0) return '-';
    return DateFormat('dd/MM').format(
      DateTime.fromMillisecondsSinceEpoch(ts),
    );
  }

  static double asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    final parsed = double.tryParse('$value');
    return parsed?.isFinite == true ? parsed! : 0;
  }

  static int asInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }
}
