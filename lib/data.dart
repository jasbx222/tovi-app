import 'session.dart';

/// Safe readers for the loosely typed JSON the API returns.
String asText(Object? value) => value == null ? '' : '$value'.trim();

int asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse('$value') ?? 0;
}

bool asBool(Object? value) => value == true || '$value'.toLowerCase() == 'true';

DateTime? asDate(Object? value) {
  final text = asText(value);
  if (text.isEmpty) return null;
  return DateTime.tryParse(text)?.toLocal();
}

Map<String, dynamic> asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return <String, dynamic>{};
}

List<Map<String, dynamic>> asMaps(Object? value) {
  if (value is List) return [for (final item in value) asMap(item)];
  if (value is Map && value['items'] is List) return asMaps(value['items']);
  return <Map<String, dynamic>>[];
}

String firstMeta(Map<String, dynamic> row, List<String> keys) {
  for (final key in keys) {
    final text = asText(row[key]);
    if (text.isNotEmpty) return text;
  }
  return '';
}

/// Files come back as `/api/files/{id}`. Covers and photos are public, so no token is needed.
String mediaUrl(Object? path) {
  final text = asText(path);
  if (text.isEmpty) return '';
  if (text.startsWith('http://') || text.startsWith('https://')) return text;
  return '${Session.base}$text';
}

/// Still frame for a YouTube lesson, used as the lesson poster.
String youtubeThumb(Object? id) {
  final text = asText(id);
  return text.isEmpty ? '' : 'https://img.youtube.com/vi/$text/hqdefault.jpg';
}

const _monthsAr = ['كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران', 'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول'];
const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _daysAr = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _daysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _letterAr = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
const _letterEn = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

String clock(DateTime value, bool arabic) {
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final suffix = value.hour < 12 ? (arabic ? 'ص' : 'am') : (arabic ? 'م' : 'pm');
  return '$hour:$minute $suffix';
}

String month(DateTime value, bool arabic) => (arabic ? _monthsAr : _monthsEn)[value.month - 1];
String weekday(DateTime value, bool arabic) => (arabic ? _daysAr : _daysEn)[value.weekday - 1];
String dayLetter(DateTime value, bool arabic) => (arabic ? _letterAr : _letterEn)[value.weekday - 1];

String shortDate(DateTime value, bool arabic) => '${value.day} ${month(value, arabic)}';
String longDate(DateTime value, bool arabic) => '${weekday(value, arabic)} ${value.day} ${month(value, arabic)} ${value.year}';

/// "5 minutes ago" style text for inbox items.
String ago(DateTime value, bool arabic) {
  final diff = DateTime.now().difference(value);
  if (diff.inMinutes < 1) return arabic ? 'الآن' : 'now';
  if (diff.inMinutes < 60) return arabic ? 'قبل ${diff.inMinutes} د' : '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return arabic ? 'قبل ${diff.inHours} س' : '${diff.inHours}h ago';
  if (diff.inDays < 7) return arabic ? 'قبل ${diff.inDays} يوم' : '${diff.inDays}d ago';
  return shortDate(value, arabic);
}

DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);
bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
