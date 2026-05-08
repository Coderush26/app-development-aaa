import 'package:intl/intl.dart';
import 'constants.dart';

String money(num value) =>
    '${K.currencySymbol} ${NumberFormat('#,##0').format(value)}';

String etaSec(int seconds) {
  if (seconds <= 0) return 'arriving';
  if (seconds < 60) return '${seconds}s';
  final m = (seconds / 60).round();
  return '${m}m';
}

String timeAgo(DateTime? t) {
  if (t == null) return '';
  final now = DateTime.now();
  final diff = now.difference(t);
  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return DateFormat('d MMM').format(t);
}
