import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/accounting_service.dart';
import '../utils/format.dart';

class ReportsScreen extends StatefulWidget {
  final List<TransactionEntry> txs;
  final String periodLabel;
  const ReportsScreen({super.key, required this.txs, required this.periodLabel});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _tab = 'laba';

  @override
  Widget build(BuildContext context) {
    final is_ = incomeStatement(widget.txs);
    final bs = balanceSheet(widget.txs);
    final cf = cashFlow(widget.txs);
    final tb = trialBalance(widget.txs);
    final eq = equityChanges(widget.txs, widget.periodLabel);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _tabBtn('laba', 'Laba Rugi'),
                _tabBtn('neraca', 'Neraca'),
                _tabBtn('modal', 'Perubahan Modal'),
                _tabBtn('arus', 'Arus Kas'),
                _tabBtn('saldo', 'Neraca Saldo'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_tab == 'laba') _labaCard(is_),
        if (_tab == 'neraca') _neracaCard(bs),
        if (_tab == 'modal') _modalCard(eq),
        if (_tab == 'arus') _arusCard(cf),
        if (_tab == 'saldo') _saldoCard(tb),
      ],
    );
  }

  Widget _tabBtn(String id, String label) {
    final active = _tab == id;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => setState(() => _tab = id),
      selectedColor: const Color(0xFF0F766E),
      labelStyle: TextStyle(color: active ? Colors.white : const Color(0xFF475569), fontWeight: FontWeight.w600, fontSize: 12),
      backgroundColor: Colors.white,
      side: BorderSide(color: active ? const Color(0xFF0F766E) : const Color(0xFFE2E8F0)),
      showCheckmark: false,
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
      ]),
    );
  }

  Widget _row(String label, double value, {bool bold = false, Color? color, bool indent = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(indent ? 28 : 16, 6, 16, 6),
      child: Row(children: [
        Expanded(child: Text(label, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w700 : FontWeight.w400, color: const Color(0xFF334155)))),
        Text(formatIDR(value), style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: color ?? const Color(0xFF0F172A))),
      ]),
    );
  }

  Widget _labaCard(IncomeStatement is_) {
    return Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle('Laporan Laba Rugi', 'Periode: '),
        const Divider(height: 1),
        const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('Pendapatan', style: TextStyle(fontWeight: FontWeight.w700))),
        if (is_.revenue.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: Text('Tidak ada pendapatan.', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13))),
        ...is_.revenue.map((e) => _row(' - ', e.value, indent: true)),
        _row('Total Pendapatan', is_.totalRevenue, bold: true, color: const Color(0xFF059669)),
        const SizedBox(height: 8),
        const Padding(padding: EdgeInsets.fromLTRB(16, 4, 16, 4), child: Text('Beban', style: TextStyle(fontWeight: FontWeight.w700))),
        if (is_.expense.isEmpty)
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: Text('Tidak ada beban.', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13))),
        ...is_.expense.map((e) => _row(' - ', e.value, indent: true)),
        _row('Total Beban', is_.totalExpense, bold: true, color: const Color(0xFFE11D48)),
        const Divider(),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(color: Color(0xFFF8FAFC), borderRadius: BorderRadius.vertical(bottom: Radius.circular(12))),
          child: Row(children: [
            const Expanded(child: Text('LABA (RUGI) BERSIH', style: TextStyle(fontWeight: FontWeight.w800))),
            Text(formatIDR(is_.netIncome), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: is_.netIncome >= 0 ? const Color(0xFF0F766E) : const Color(0xFFE11D48))),
          ]),
        ),
      ]),
    );
  }

  Widget _neracaCard(BalanceSheet bs) {
    final balanced = (bs.totalAssets - (bs.totalLiabilities + bs.totalEquity)).abs() < 2;
    return Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle('Neraca (Laporan Posisi Keuangan)', 'Per '),
        const Divider(height: 1),
        LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth > 900;
          final left = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('Aset', style: TextStyle(fontWeight: FontWeight.w700))),
            ...bs.assets.map((e) => _row(' - ', e.value, indent: true)),
            _row('Total Aset', bs.totalAssets, bold: true),
          ]);
          final right = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('Liabilitas', style: TextStyle(fontWeight: FontWeight.w700))),
            if (bs.liabilities.isEmpty)
              const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6), child: Text('Tidak ada liabilitas.', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13))),
            ...bs.liabilities.map((e) => _row(' - ', e.value, indent: true)),
            _row('Total Liabilitas', bs.totalLiabilities, bold: true),
            const SizedBox(height: 8),
            const Padding(padding: EdgeInsets.fromLTRB(16, 4, 16, 4), child: Text('Ekuitas', style: TextStyle(fontWeight: FontWeight.w700))),
            ...bs.equityBase.map((e) => _row(' - ', e.value, indent: true)),
            _row('Laba Bersih Periode Berjalan', bs.netIncome, indent: true),
            if (bs.prive > 0) _row('Prive', bs.prive, indent: true, color: const Color(0xFFE11D48)),
            _row('Total Ekuitas', bs.totalEquity, bold: true),
            const Divider(),
            _row('Total Liabilitas + Ekuitas', bs.totalLiabilities + bs.totalEquity, bold: true),
          ]);
          if (wide) return Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: left), Expanded(child: right)]));
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [left, const Divider(), right, const SizedBox(height: 8)]);
        }),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: balanced ? const Color(0xFFECFDF5) : const Color(0xFFFFF1F2), borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12))),
          child: Text(
            balanced ? 'Neraca seimbang (Aset = Liabilitas + Ekuitas).' : 'Neraca tidak seimbang — periksa transaksi.',
            style: TextStyle(fontSize: 12, color: balanced ? const Color(0xFF065F46) : const Color(0xFF9F1239), fontWeight: FontWeight.w500),
          ),
        ),
      ]),
    );
  }

  Widget _modalCard(EquityChanges eq) {
    return Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle('Laporan Perubahan Modal', 'Periode: '),
        const Divider(height: 1),
        _row('Modal Awal', eq.modalAwal),
        _row('Setoran Modal Tambahan', eq.additional),
        _row('Laba Bersih Periode Berjalan', eq.netIncome, color: eq.netIncome >= 0 ? const Color(0xFF059669) : const Color(0xFFE11D48)),
        _row('Prive', eq.prive, color: const Color(0xFFE11D48)),
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            const Expanded(child: Text('Modal Akhir', style: TextStyle(fontWeight: FontWeight.w800))),
            Text(formatIDR(eq.ending), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Color(0xFF0F766E))),
          ]),
        ),
      ]),
    );
  }

  Widget _arusCard(CashFlow cf) {
    Widget section(String title, List<CashFlowItem> items, double net) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            if (items.isEmpty) const Text('Tidak ada arus kas.', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
            ...items.map((it) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(child: Text(it.desc, style: const TextStyle(fontSize: 12, color: Color(0xFF475569)), overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                Text(formatIDR(it.amount), style: TextStyle(fontSize: 12, color: it.amount >= 0 ? const Color(0xFF059669) : const Color(0xFFE11D48))),
              ]),
            )),
            const Divider(),
            Row(children: [
              const Expanded(child: Text('Net', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
              Text(formatIDR(net), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: net >= 0 ? const Color(0xFF059669) : const Color(0xFFE11D48))),
            ]),
          ]),
        ),
      );
    }

    return Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle('Laporan Arus Kas', 'Periode:  (metode langsung - ringkas)'),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(builder: (context, c) {
            final wide = c.maxWidth > 900;
            final children = [
              section('Aktivitas Operasi', cf.operatingItems, cf.operating),
              section('Aktivitas Investasi', cf.investingItems, cf.investing),
              section('Aktivitas Pendanaan', cf.financingItems, cf.financing),
            ];
            if (wide) {
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: children[0]),
                const SizedBox(width: 12),
                Expanded(child: children[1]),
                const SizedBox(width: 12),
                Expanded(child: children[2]),
              ]);
            }
            return Column(children: [children[0], const SizedBox(height: 12), children[1], const SizedBox(height: 12), children[2]]);
          }),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(color: Color(0xFFF8FAFC), borderRadius: BorderRadius.vertical(bottom: Radius.circular(12))),
          child: Column(children: [
            Row(children: [
              const Expanded(child: Text('Kenaikan/(Penurunan) Kas Bersih', style: TextStyle(fontWeight: FontWeight.w700))),
              Text(formatIDR(cf.net), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: cf.net >= 0 ? const Color(0xFF0F766E) : const Color(0xFFE11D48))),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              const Expanded(child: Text('Saldo Kas & Bank Akhir (buku besar)', style: TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
              Text(formatIDR(accountBalance('111', widget.txs) + accountBalance('112', widget.txs)), style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _saldoCard(TrialBalance tb) {
    final balanced = (tb.totalDebit - tb.totalCredit).abs() < 2;
    return Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle('Neraca Saldo', 'Periode: '),
        const Divider(height: 1),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: MaterialStateProperty.all(const Color(0xFFF8FAFC)),
            columns: const [
              DataColumn(label: Text('Kode')),
              DataColumn(label: Text('Nama Akun')),
              DataColumn(label: Text('Debit'), numeric: true),
              DataColumn(label: Text('Kredit'), numeric: true),
            ],
            rows: [
              ...tb.rows.map((r) => DataRow(cells: [
                DataCell(Text(r.account.code)),
                DataCell(Text(r.account.name)),
                DataCell(Text(r.debit > 0 ? formatIDR(r.debit) : '-')),
                DataCell(Text(r.credit > 0 ? formatIDR(r.credit) : '-')),
              ])),
              DataRow(
                color: MaterialStateProperty.all(const Color(0xFFF8FAFC)),
                cells: [
                  const DataCell(Text('')),
                  const DataCell(Text('Total', style: TextStyle(fontWeight: FontWeight.w700))),
                  DataCell(Text(formatIDR(tb.totalDebit), style: const TextStyle(fontWeight: FontWeight.w700))),
                  DataCell(Text(formatIDR(tb.totalCredit), style: const TextStyle(fontWeight: FontWeight.w700))),
                ],
              ),
            ],
          ),
        ),
        if (tb.rows.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Tidak ada data.', style: TextStyle(color: Color(0xFF64748B))))),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: balanced ? const Color(0xFFECFDF5) : const Color(0xFFFFF1F2), borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12))),
          child: Text(
            balanced ? 'Neraca saldo seimbang (total debit = total kredit).' : 'Neraca saldo tidak seimbang.',
            style: TextStyle(fontSize: 12, color: balanced ? const Color(0xFF065F46) : const Color(0xFF9F1239), fontWeight: FontWeight.w500),
          ),
        ),
      ]),
    );
  }
}
