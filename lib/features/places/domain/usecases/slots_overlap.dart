bool slotsOverlap({
  required Duration aStart,
  required int aDayOffset,
  required int aMinutes,
  required Duration bStart,
  required int bDayOffset,
  required int bMinutes,
}) {
  final a0 = aDayOffset * 1440 + aStart.inMinutes;
  final a1 = a0 + aMinutes;
  final b0 = bDayOffset * 1440 + bStart.inMinutes;
  final b1 = b0 + bMinutes;
  return a0 < b1 && b0 < a1;
}
