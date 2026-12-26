String _two(int value) => value.toString().padLeft(2, '0');

/// „05.03.2026.“
String formatDate(DateTime date) => '${_two(date.day)}.${_two(date.month)}.${date.year}.';

/// „09:00“
String formatClock(DateTime time) => '${_two(time.hour)}:${_two(time.minute)}';

/// „09:00 - 10:30“
String formatTimeRange(DateTime start, DateTime end) => '${formatClock(start)} - ${formatClock(end)}';

/// „3.000 RSD“
String formatPrice(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '$buffer RSD';
}
