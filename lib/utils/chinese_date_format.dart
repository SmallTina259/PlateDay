const _cnMonths = [
  '一月', '二月', '三月', '四月', '五月', '六月',
  '七月', '八月', '九月', '十月', '十一月', '十二月',
];

const _cnWeekdays = [
  '星期一', '星期二', '星期三', '星期四', '星期五', '星期六', '星期日',
];

String _toChineseDay(int day) {
  const digits = ['零', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
  if (day <= 10) return day == 10 ? '十' : digits[day];
  if (day < 20) return '十${digits[day % 10]}';
  if (day == 20) return '二十';
  if (day < 30) return '二十${digits[day % 10]}';
  if (day == 30) return '三十';
  return '三十一';
}

/// YYYY-MM-DD（用于 SQLite date_key 索引）。
String formatDateKey(DateTime dt) {
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '${dt.year}-$m-$d';
}

/// YYYY-MM（用于按月查询）。
String formatYearMonth(DateTime dt) {
  final m = dt.month.toString().padLeft(2, '0');
  return '${dt.year}-$m';
}

/// 手账风中文日期，例如「十二月十日，星期四」。
String formatChineseFullDate(DateTime dt) {
  final month = _cnMonths[dt.month - 1];
  final day = _toChineseDay(dt.day);
  final weekday = _cnWeekdays[dt.weekday - 1];
  return '$month$day日，$weekday';
}

/// 中文月份，例如「十二月」。
String formatChineseMonth(DateTime dt) => _cnMonths[dt.month - 1];

/// 短日期，例如「12月10日」。
String formatShortMonthDay(DateTime dt) => '${dt.month}月${dt.day}日';

/// 时间 HH:mm。
String formatTimeHHmm(DateTime dt) {
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m';
}
