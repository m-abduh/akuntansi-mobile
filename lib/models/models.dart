enum AccountType { asset, liability, equity, revenue, expense }

class Account {
  final String code;
  final String name;
  final AccountType type;
  final String normal; // debit/credit
  final String subgroup;
  const Account({
    required this.code,
    required this.name,
    required this.type,
    required this.normal,
    required this.subgroup,
  });
}

class JournalLine {
  final String accountCode;
  final String accountName;
  final double debit;
  final double credit;
  const JournalLine({
    required this.accountCode,
    required this.accountName,
    required this.debit,
    required this.credit,
  });

  Map<String, dynamic> toJson() => {
        'accountCode': accountCode,
        'accountName': accountName,
        'debit': debit,
        'credit': credit,
      };

  factory JournalLine.fromJson(Map<String, dynamic> j) => JournalLine(
        accountCode: j['accountCode'] as String,
        accountName: j['accountName'] as String,
        debit: (j['debit'] as num).toDouble(),
        credit: (j['credit'] as num).toDouble(),
      );
}

enum TxSource { manual, voice, ai }

class TransactionEntry {
  final String id;
  final String date; // YYYY-MM-DD
  final String? ref;
  final String description;
  final String category;
  final String? contact;
  final List<JournalLine> lines;
  final TxSource source;

  const TransactionEntry({
    required this.id,
    required this.date,
    this.ref,
    required this.description,
    required this.category,
    this.contact,
    required this.lines,
    required this.source,
  });

  double get amount => lines.fold(0.0, (s, l) => s + l.debit);

  TransactionEntry copyWith({String? id, String? ref}) => TransactionEntry(
        id: id ?? this.id,
        date: date,
        ref: ref ?? this.ref,
        description: description,
        category: category,
        contact: contact,
        lines: lines,
        source: source,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'ref': ref,
        'description': description,
        'category': category,
        'contact': contact,
        'source': source.name,
        'lines': lines.map((l) => l.toJson()).toList(),
      };

  factory TransactionEntry.fromJson(Map<String, dynamic> j) => TransactionEntry(
        id: j['id'] as String,
        date: j['date'] as String,
        ref: j['ref'] as String?,
        description: j['description'] as String? ?? '',
        category: j['category'] as String? ?? 'Umum',
        contact: j['contact'] as String?,
        source: TxSource.values.firstWhere((e) => e.name == j['source'], orElse: () => TxSource.manual),
        lines: ((j['lines'] as List?) ?? []).map((e) => JournalLine.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class Contact {
  final String id;
  final String name;
  final String type; // customer/supplier
  final String? phone;
  const Contact({required this.id, required this.name, required this.type, this.phone});

  factory Contact.fromJson(Map<String, dynamic> j) => Contact(
        id: j['id'] as String,
        name: j['name'] as String,
        type: j['type'] as String? ?? 'customer',
        phone: j['phone'] as String?,
      );
}

const accounts = <Account>[
  Account(code: '111', name: 'Kas', type: AccountType.asset, normal: 'debit', subgroup: 'Aset Lancar'),
  Account(code: '112', name: 'Bank BCA', type: AccountType.asset, normal: 'debit', subgroup: 'Aset Lancar'),
  Account(code: '113', name: 'Piutang Usaha', type: AccountType.asset, normal: 'debit', subgroup: 'Aset Lancar'),
  Account(code: '114', name: 'Persediaan Barang', type: AccountType.asset, normal: 'debit', subgroup: 'Aset Lancar'),
  Account(code: '115', name: 'Sewa Dibayar Dimuka', type: AccountType.asset, normal: 'debit', subgroup: 'Aset Lancar'),
  Account(code: '116', name: 'Perlengkapan', type: AccountType.asset, normal: 'debit', subgroup: 'Aset Lancar'),
  Account(code: '121', name: 'Peralatan', type: AccountType.asset, normal: 'debit', subgroup: 'Aset Tetap'),
  Account(code: '122', name: 'Kendaraan', type: AccountType.asset, normal: 'debit', subgroup: 'Aset Tetap'),
  Account(code: '123', name: 'Akumulasi Penyusutan', type: AccountType.asset, normal: 'credit', subgroup: 'Aset Tetap'),
  Account(code: '211', name: 'Utang Usaha', type: AccountType.liability, normal: 'credit', subgroup: 'Liabilitas Jangka Pendek'),
  Account(code: '212', name: 'Utang Gaji', type: AccountType.liability, normal: 'credit', subgroup: 'Liabilitas Jangka Pendek'),
  Account(code: '213', name: 'PPN Keluaran', type: AccountType.liability, normal: 'credit', subgroup: 'Liabilitas Jangka Pendek'),
  Account(code: '221', name: 'Utang Bank', type: AccountType.liability, normal: 'credit', subgroup: 'Liabilitas Jangka Panjang'),
  Account(code: '311', name: 'Modal Pemilik', type: AccountType.equity, normal: 'credit', subgroup: 'Ekuitas'),
  Account(code: '312', name: 'Prive', type: AccountType.equity, normal: 'debit', subgroup: 'Ekuitas'),
  Account(code: '313', name: 'Laba Ditahan', type: AccountType.equity, normal: 'credit', subgroup: 'Ekuitas'),
  Account(code: '411', name: 'Pendapatan Jasa', type: AccountType.revenue, normal: 'credit', subgroup: 'Pendapatan'),
  Account(code: '412', name: 'Pendapatan Penjualan', type: AccountType.revenue, normal: 'credit', subgroup: 'Pendapatan'),
  Account(code: '413', name: 'Pendapatan Lain-lain', type: AccountType.revenue, normal: 'credit', subgroup: 'Pendapatan'),
  Account(code: '511', name: 'Beban Gaji', type: AccountType.expense, normal: 'debit', subgroup: 'Beban Operasional'),
  Account(code: '512', name: 'Beban Sewa', type: AccountType.expense, normal: 'debit', subgroup: 'Beban Operasional'),
  Account(code: '513', name: 'Beban Listrik & Air', type: AccountType.expense, normal: 'debit', subgroup: 'Beban Operasional'),
  Account(code: '514', name: 'Beban Perlengkapan', type: AccountType.expense, normal: 'debit', subgroup: 'Beban Operasional'),
  Account(code: '515', name: 'Beban Internet & Telepon', type: AccountType.expense, normal: 'debit', subgroup: 'Beban Operasional'),
  Account(code: '516', name: 'Beban Transportasi', type: AccountType.expense, normal: 'debit', subgroup: 'Beban Operasional'),
  Account(code: '517', name: 'Beban Penyusutan', type: AccountType.expense, normal: 'debit', subgroup: 'Beban Operasional'),
  Account(code: '518', name: 'Beban Pemasaran', type: AccountType.expense, normal: 'debit', subgroup: 'Beban Operasional'),
  Account(code: '519', name: 'Beban Lain-lain', type: AccountType.expense, normal: 'debit', subgroup: 'Beban Operasional'),
  Account(code: '521', name: 'Harga Pokok Penjualan', type: AccountType.expense, normal: 'debit', subgroup: 'Harga Pokok'),
];

final accountMap = {for (final a in accounts) a.code: a};
