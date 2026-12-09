const List<String> trDaysShort = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const List<String> trMonthsShort = [
  'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
  'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
];

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime addDays(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

String hourLabel(int hour) => '${hour.toString().padLeft(2, '0')}:00';

String dayMonthShort(DateTime d) => '${d.day} ${trMonthsShort[d.month - 1]}';

String dayMonthWeekday(DateTime d) =>
    '${d.day} ${trMonthsShort[d.month - 1]} ${trDaysShort[d.weekday - 1]}';

String formatInt(int value) {
  final isNeg = value < 0;
  final digits = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return isNeg ? '-${buf.toString()}' : buf.toString();
}