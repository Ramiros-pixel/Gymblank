/// Format tanggal & jam berbahasa Indonesia.
/// Dipakai layar member (jadwal, booking) agar label konsisten.
const List<String> _weekdayLong = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const List<String> _weekdayShort = [
  'Sen',
  'Sel',
  'Rab',
  'Kam',
  'Jum',
  'Sab',
  'Min',
];

const List<String> _monthLong = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const List<String> _monthShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _two(int v) => v.toString().padLeft(2, '0');

/// Tanggal ISO (yyyy-MM-dd) untuk payload backend & filter jadwal.
String isoDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

/// Ambil bagian tanggal dari nilai ISO apa pun (date-only atau datetime).
DateTime? parseDateOnly(String? value) {
  if (value == null || value.isEmpty) return null;
  final raw = value.length >= 10 ? value.substring(0, 10) : value;
  return DateTime.tryParse(raw);
}

/// "2 Des"
String formatDayMonth(DateTime d) => '${d.day} ${_monthShort[d.month - 1]}';

/// "Selasa, 2 Desember 2026"
String formatLongDate(DateTime d) =>
    '${_weekdayLong[d.weekday - 1]}, ${d.day} ${_monthLong[d.month - 1]} ${d.year}';

/// "Sen"/"Sel"/... untuk pemilih tanggal.
String weekdayShort(DateTime d) => _weekdayShort[d.weekday - 1];

/// Ambil jam "HH:mm" dari "HH:MM:SS", "yyyy-MM-ddTHH:MM:SSZ", atau "HH:MM".
String formatTimeHm(String? value) {
  if (value == null || value.isEmpty) return '--:--';
  final tIndex = value.indexOf('T');
  final timePart = tIndex >= 0 ? value.substring(tIndex + 1) : value;
  if (timePart.length < 5) return timePart;
  return timePart.substring(0, 5);
}

/// "18:00 - 19:00"
String formatTimeRange(String? start, String? end) =>
    '${formatTimeHm(start)} - ${formatTimeHm(end)}';

/// Gabungkan schedule_date + start_time menjadi DateTime lokal.
DateTime? combineDateTime(String? date, String? time) {
  final d = parseDateOnly(date);
  if (d == null) return null;
  final hm = formatTimeHm(time);
  final parts = hm.split(':');
  if (parts.length != 2) return d;
  final h = int.tryParse(parts[0]) ?? 0;
  final m = int.tryParse(parts[1]) ?? 0;
  return DateTime(d.year, d.month, d.day, h, m);
}
