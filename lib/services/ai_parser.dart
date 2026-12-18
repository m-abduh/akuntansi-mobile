import '../models/models.dart';
import '../utils/format.dart';

class ParseResult {
  final bool ok;
  final TransactionEntry? transaction;
  final String explanation;
  final double confidence;
  final Map<String, String> detected;
  const ParseResult({
    required this.ok,
    this.transaction,
    required this.explanation,
    required this.confidence,
    required this.detected,
  });
}

class _Method {
  final String cashCode;
  final String cashName;
  const _Method(this.cashCode, this.cashName);
}

class _Built {
  final String description;
  final String category;
  final List<JournalLine> lines;
  const _Built(this.description, this.category, this.lines);
}

class _Rule {
  final List<String> keywords;
  final _Built? Function(double amount, String text, _Method method) build;
  const _Rule(this.keywords, this.build);
}

int _parseAmount(String text) {
  final t = text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  final re1 = RegExp(r'rp\s*([\d.,]+)\s*(juta|jt|miliar|milyar|m|ribu|rb|k)?', caseSensitive: false);
  final re2 = RegExp(r'([\d.,]+)\s*(juta|jt|miliar|milyar|ribu|rb|k)\b', caseSensitive: false);
  RegExpMatch? m = re1.firstMatch(t) ?? re2.firstMatch(t);
  if (m != null) {
    var numStr = m.group(1)!.replaceAll('.', '').replaceAll(',', '.');
    if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(m.group(1)!)) {
      numStr = m.group(1)!.replaceAll('.', '');
    }
    var val = double.tryParse(numStr) ?? 0;
    final unit = (m.group(2) ?? '').toLowerCase();
    if (unit == 'juta' || unit == 'jt') val *= 1000000;
    else if (unit == 'miliar' || unit == 'milyar' || unit == 'm') val *= 1000000000;
    else if (unit == 'ribu' || unit == 'rb' || unit == 'k') val *= 1000;
    return val.round();
  }
  final plain = RegExp(r'(\d[\d.]*)(?!\s*(juta|jt|ribu|rb))').firstMatch(t);
  if (plain != null) {
    final raw = plain.group(1)!;
    if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(raw)) {
      return int.tryParse(raw.replaceAll('.', '')) ?? 0;
    }
    return int.tryParse(raw.replaceAll(RegExp(r'[.,]'), '')) ?? 0;
  }
  return 0;
}

_Method _detectMethod(String text) {
  final t = text.toLowerCase();
  if (t.contains('bank') || t.contains('transfer') || t.contains('bca') || t.contains('rek') || t.contains('rekening')) {
    return const _Method('112', 'Bank BCA');
  }
  return const _Method('111', 'Kas');
}

String? _detectContact(String text) {
  final m = RegExp(r'(?:dari|ke|kepada|dengan|klien|customer|supplier)\s+([A-Za-z][A-Za-z0-9 .,&-]{2,40})', caseSensitive: false).firstMatch(text);
  if (m != null) return m.group(1)!.trim().replaceAll(RegExp(r'[.]+$'), '');
  return null;
}

final List<_Rule> _rules = [
  _Rule(['gaji', 'upah'], (amount, _t, method) => _Built('Pembayaran gaji karyawan', 'Beban', [
    JournalLine(accountCode: '511', accountName: 'Beban Gaji', debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['sewa'], (amount, _t, method) => _Built('Pembayaran beban sewa', 'Beban', [
    JournalLine(accountCode: '512', accountName: 'Beban Sewa', debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['listrik', 'air', 'pln', 'pdam', 'token listrik'], (amount, _t, method) => _Built('Pembayaran listrik & air', 'Beban', [
    JournalLine(accountCode: '513', accountName: 'Beban Listrik & Air', debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['internet', 'telepon', 'pulsa', 'wifi'], (amount, _t, method) => _Built('Pembayaran internet & telepon', 'Beban', [
    JournalLine(accountCode: '515', accountName: 'Beban Internet & Telepon', debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['transport', 'ongkir', 'bensin', 'gojek', 'grab', 'parkir'], (amount, _t, method) => _Built('Pembayaran beban transportasi', 'Beban', [
    JournalLine(accountCode: '516', accountName: 'Beban Transportasi', debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['iklan', 'pemasaran', 'marketing', 'ads'], (amount, _t, method) => _Built('Pembayaran beban pemasaran', 'Beban', [
    JournalLine(accountCode: '518', accountName: 'Beban Pemasaran', debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['perlengkapan', 'atk', 'alat tulis', 'supplies', 'kertas', 'tinta'], (amount, _t, method) => _Built('Pembelian perlengkapan', 'Perlengkapan', [
    JournalLine(accountCode: '116', accountName: 'Perlengkapan', debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['persediaan', 'stok barang', 'barang dagang'], (amount, _t, method) => _Built('Pembelian persediaan barang', 'Persediaan', [
    JournalLine(accountCode: '114', accountName: 'Persediaan Barang', debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['peralatan', 'komputer', 'laptop', 'printer', 'mesin'], (amount, text, method) {
    final kredit = text.toLowerCase().contains('kredit') || text.toLowerCase().contains('utang');
    return _Built('Pembelian peralatan', 'Peralatan', [
      JournalLine(accountCode: '121', accountName: 'Peralatan', debit: amount.toDouble(), credit: 0),
      kredit
          ? JournalLine(accountCode: '211', accountName: 'Utang Usaha', debit: 0, credit: amount.toDouble())
          : JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
    ]);
  }),
  _Rule(['kendaraan', 'motor', 'mobil'], (amount, text, method) {
    final kredit = text.toLowerCase().contains('kredit') || text.toLowerCase().contains('utang');
    return _Built('Pembelian kendaraan', 'Peralatan', [
      JournalLine(accountCode: '122', accountName: 'Kendaraan', debit: amount.toDouble(), credit: 0),
      kredit
          ? JournalLine(accountCode: '211', accountName: 'Utang Usaha', debit: 0, credit: amount.toDouble())
          : JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
    ]);
  }),
  _Rule(['pendapatan jasa', 'terima jasa', 'jual jasa', 'jasa konsultasi', 'invoice jasa', 'fee'], (amount, _t, method) => _Built('Penerimaan pendapatan jasa', 'Pendapatan', [
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: '411', accountName: 'Pendapatan Jasa', debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['penjualan', 'jual barang', 'omzet', 'pendapatan penjualan'], (amount, _t, method) => _Built('Penerimaan penjualan barang', 'Penjualan', [
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: '412', accountName: 'Pendapatan Penjualan', debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['pendapatan lain', 'bunga', 'komisi'], (amount, _t, method) => _Built('Penerimaan pendapatan lain-lain', 'Pendapatan', [
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: '413', accountName: 'Pendapatan Lain-lain', debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['modal', 'setor modal', 'setoran modal', 'tambah modal'], (amount, _t, method) => _Built('Setoran modal pemilik', 'Modal', [
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: '311', accountName: 'Modal Pemilik', debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['prive', 'ambil uang', 'ambil kas', 'penarikan'], (amount, _t, method) => _Built('Prive (penarikan pemilik)', 'Modal', [
    JournalLine(accountCode: '312', accountName: 'Prive', debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['bayar utang', 'pelunasan utang', 'lunasi utang', 'cicil utang'], (amount, _t, method) => _Built('Pembayaran utang usaha', 'Utang', [
    JournalLine(accountCode: '211', accountName: 'Utang Usaha', debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
  ])),
  _Rule(['terima piutang', 'pelunasan piutang', 'piutang dibayar', 'tagih piutang'], (amount, _t, method) => _Built('Penerimaan pelunasan piutang', 'Piutang', [
    JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: amount.toDouble(), credit: 0),
    JournalLine(accountCode: '113', accountName: 'Piutang Usaha', debit: 0, credit: amount.toDouble()),
  ])),
];

ParseResult parseVoiceCommand(String text) {
  final t = text.toLowerCase();
  final amount = _parseAmount(t);
  final method = _detectMethod(t);
  final contact = _detectContact(text);

  if (amount <= 0) {
    return ParseResult(
      ok: false,
      explanation: 'Nominal tidak terdeteksi. Sebutkan jumlah, contoh: "bayar gaji 5 juta".',
      confidence: 0,
      detected: {'amount': '0', 'method': method.cashName, 'kind': '-', 'contact': contact ?? ''},
    );
  }

  _Rule? matched;
  int bestScore = 0;
  for (final rule in _rules) {
    for (final kw in rule.keywords) {
      if (t.contains(kw) && kw.length > bestScore) {
        matched = rule;
        bestScore = kw.length;
      }
    }
  }

  if (matched == null) {
    if (t.contains('terima') || t.contains('dapat') || t.contains('masuk') || t.contains('diterima')) {
      matched = _rules.firstWhere((r) => r.keywords.contains('pendapatan jasa'));
    } else if (t.contains('bayar') || t.contains('beli') || t.contains('keluar') || t.contains('biaya')) {
      final built = _Built('Pembayaran beban lain-lain', 'Beban', [
        JournalLine(accountCode: '519', accountName: 'Beban Lain-lain', debit: amount.toDouble(), credit: 0),
        JournalLine(accountCode: method.cashCode, accountName: method.cashName, debit: 0, credit: amount.toDouble()),
      ]);
      return ParseResult(
        ok: true,
        confidence: 0.62,
        explanation: 'Terdeteksi pengeluaran umum sebesar  dari . Kategori diarahkan ke Beban Lain-lain (bisa diubah manual).',
        detected: {'amount': formatIDR(amount.toDouble()), 'method': method.cashName, 'kind': 'Beban Lain-lain', 'contact': contact ?? ''},
        transaction: TransactionEntry(
          id: '',
          date: todayISO(),
          description: built.description,
          category: built.category,
          contact: contact,
          lines: built.lines,
          source: TxSource.ai,
        ),
      );
    }
  }

  if (matched == null) {
    return ParseResult(
      ok: false,
      confidence: 0.2,
      explanation: 'Nominal  terdeteksi, tapi jenis transaksi belum dikenali. Coba: "bayar gaji 5 juta", "terima pendapatan jasa 2 juta", "beli perlengkapan 500 ribu".',
      detected: {'amount': formatIDR(amount.toDouble()), 'method': method.cashName, 'kind': 'tidak dikenal', 'contact': contact ?? ''},
    );
  }

  final built = matched.build(amount.toDouble(), t, method)!;
  var desc = built.description;
  if (t.contains('bank') || t.contains('transfer') || t.contains('bca')) desc += ' (via Bank)';
  if (contact != null) desc += ' - ';
  return ParseResult(
    ok: true,
    confidence: 0.93,
    explanation: 'AI mengenali:  sebesar . Jurnal debit/kredit seimbang dibuat otomatis.',
    detected: {'amount': formatIDR(amount.toDouble()), 'method': method.cashName, 'kind': built.category, 'contact': contact ?? ''},
    transaction: TransactionEntry(
      id: '',
      date: todayISO(),
      description: desc,
      category: built.category,
      contact: contact,
      lines: built.lines,
      source: TxSource.ai,
    ),
  );
}
