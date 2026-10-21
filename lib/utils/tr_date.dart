const List<String> trMonths = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];
const List<String> trMonthsShort = [
  'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
  'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
];
// DateTime.weekday: Pazartesi = 1 ... Pazar = 7
const List<String> trDays = [
  'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar',
];
const List<String> trDaysShort = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Yaz/kış saati kaymasından etkilenmeyen gün ekleme.
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String dayMonth(DateTime d) => '${d.day} ${trMonths[d.month - 1]}';
String dayMonthShort(DateTime d) => '${d.day} ${trMonthsShort[d.month - 1]}';
String dayMonthWeekday(DateTime d) =>
    '${d.day} ${trMonths[d.month - 1]} ${trDays[d.weekday - 1]}';

String hourLabel(int h) => '${h.toString().padLeft(2, '0')}:00';

/// 5210 -> "5.210"
String formatInt(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}
