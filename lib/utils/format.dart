import 'package:intl/intl.dart';

final _idr = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

String formatIDR(double n) => _idr.format(n);

String todayISO() {
  final d = DateTime.now();
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

String monthLabel(String iso) {
  final parts = iso.split('-');
  final y = parts[0];
  final m = int.parse(parts[1]);
  const names = [
    'Januari','Februari','Maret','April','Mei','Juni',
    'Juli','Agustus','September','Oktober','November','Desember'
  ];
  return '${names[m - 1]} $y';
}

String formatDate(String iso) {
  try {
    final d = DateTime.parse(iso);
    const months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    final day = d.day.toString().padLeft(2, '0');
    final mon = months[d.month - 1];
    return '$day $mon ${d.year}';
  } catch (_) {
    return iso;
  }
}

bool inPeriod(String date, String period) {
  if (period == 'all') return true;
  return date.startsWith(period);
}
