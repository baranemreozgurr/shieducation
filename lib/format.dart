// Tarih / saat biçimlendirme ve ders programı sabitleri.

const List<(String, String)> kLessonTimes = [
  ('09:00', '09:45'),
  ('10:00', '10:45'),
  ('11:00', '11:45'),
  ('13:00', '13:45'),
  ('14:00', '14:45'),
  ('15:00', '15:45'),
];

const List<String> kDayNames = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

const List<String> kDayShort = ['PZT', 'SAL', 'ÇAR', 'PER', 'CUM', 'CMT'];

const List<String> kMonths = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

String slotRange(int slot) =>
    (slot >= 0 && slot < kLessonTimes.length) ? '${kLessonTimes[slot].$1} – ${kLessonTimes[slot].$2}' : '';

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Örn: "17 Aralık Çarşamba"
String trDateLong(DateTime d) => '${d.day} ${kMonths[d.month - 1]} ${kDayNames[d.weekday - 1]}';

/// Örn: "17 Aralık"
String trDateShort(DateTime d) => '${d.day} ${kMonths[d.month - 1]}';

/// Örn: "17 Aralık 2026"
String trDateFull(DateTime d) => '${d.day} ${kMonths[d.month - 1]} ${d.year}';

/// Pazartesi = 0 ... Pazar = 6
int dayIndex(DateTime d) => d.weekday - 1;

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

/// Etüt seansı saat seçenekleri (08:00 – 20:00, yarım saat arayla).
final List<String> kTimeOptions = [
  for (var m = 8 * 60; m <= 20 * 60; m += 30)
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}',
];

String timeAgoTr(DateTime d) {
  final now = DateTime.now();
  final diff = now.difference(d);
  if (diff.inDays == 0) return 'Bugün';
  if (diff.inDays == 1) return 'Dün';
  if (diff.inDays > 1 && diff.inDays < 7) return '${diff.inDays} gün önce';
  return trDateShort(d);
}
