String _two(int n) => n.toString().padLeft(2, '0');

/// Formats a countdown as `M:SS`, or `H:MM:SS` when an hour or longer.
/// Rounds up to the next whole second so the display reads 0:00 only at zero.
String formatCountdown(Duration d) {
  final totalSeconds = (d.inMilliseconds / 1000).ceil();
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  return h > 0 ? '$h:${_two(m)}:${_two(s)}' : '$m:${_two(s)}';
}

/// Formats a wall clock time as `h:mm:ss AM`.
String formatClock(DateTime t) {
  final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final suffix = t.hour < 12 ? 'AM' : 'PM';
  return '$hour12:${_two(t.minute)}:${_two(t.second)} $suffix';
}

/// Formats a chip amount with thousands separators, e.g. 10000 -> 10,000.
String formatChips(int amount) {
  final s = amount.abs().toString();
  final buf = StringBuffer(amount < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}
