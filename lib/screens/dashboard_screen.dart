import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/accounting_service.dart';
import '../utils/format.dart';

class DashboardScreen extends StatelessWidget {
  final List<TransactionEntry> txs;
  final List<TransactionEntry> recent;
  final String periodLabel;
  final VoidCallback onGoJournal;
  final VoidCallback onGoInput;

  const DashboardScreen({
    super.key,
    required this.txs,
    required this.recent,
    required this.periodLabel,
    required this.onGoJournal,
    required this.onGoInput,
  });

  @override
  Widget build(BuildContext context) {
    final is_ = incomeStatement(txs);
    final totalAsset = sumByType(AccountType.asset, txs);
    final cash = accountBalance('111', txs);
    final bank = accountBalance('112', txs);
    final ar = accountBalance('113', txs);
    final ap = accountBalance('211', txs);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _StatCard(label: 'Total Aset', value: formatIDR(totalAsset), icon: Icons.account_balance_wallet, color: const Color(0xFF0F766E), sub: 'Kas + Bank + Piutang + Aset', width: _cardWidth(context)),
            _StatCard(label: 'Pendapatan', value: formatIDR(is_.totalRevenue), icon: Icons.trending_up, color: const Color(0xFF059669), sub: periodLabel, width: _cardWidth(context)),
            _StatCard(label: 'Beban', value: formatIDR(is_.totalExpense), icon: Icons.trending_down, color: const Color(0xFFE11D48), sub: periodLabel, width: _cardWidth(context)),
            _StatCard(label: 'Laba Bersih', value: formatIDR(is_.netIncome), icon: Icons.account_balance, color: const Color(0xFFD97706), sub: is_.netIncome >= 0 ? 'Profit' : 'Rugi', width: _cardWidth(context)),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth > 900;
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: _RecentCard(recent: recent, onGoJournal: onGoJournal)),
                const SizedBox(width: 16),
                Expanded(child: Column(children: [
                  _PositionCard(cash: cash, bank: bank, ar: ar, ap: ap),
                  const SizedBox(height: 16),
                  _AiFlowCard(onGoInput: onGoInput),
                ])),
              ],
            );
          }
          return Column(children: [
            _RecentCard(recent: recent, onGoJournal: onGoJournal),
            const SizedBox(height: 16),
            _PositionCard(cash: cash, bank: bank, ar: ar, ap: ap),
            const SizedBox(height: 16),
            _AiFlowCard(onGoInput: onGoInput),
          ]);
        }),
      ],
    );
  }

  double _cardWidth(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w > 1200) return (w - 280 - 32 - 36) / 4;
    if (w > 700) return (w - 32 - 12) / 2;
    return w - 32;
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String sub;
  final double width;
  const _StatCard({required this.label, required this.value, required this.icon, required this.color, required this.sub, required this.width});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                  const SizedBox(height: 8),
                  Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                  const SizedBox(height: 4),
                  Text(sub, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                ]),
              ),
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  final List<TransactionEntry> recent;
  final VoidCallback onGoJournal;
  const _RecentCard({required this.recent, required this.onGoJournal});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                const Expanded(child: Text('Transaksi Terbaru', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
                TextButton(onPressed: onGoJournal, child: const Text('Lihat jurnal')),
              ],
            ),
          ),
          const Divider(height: 1),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: MaterialStateProperty.all(const Color(0xFFF8FAFC)),
              columns: const [
                DataColumn(label: Text('Tanggal')),
                DataColumn(label: Text('Ref')),
                DataColumn(label: Text('Deskripsi')),
                DataColumn(label: Text('Sumber')),
                DataColumn(label: Text('Nominal'), numeric: true),
              ],
              rows: recent.map((t) => DataRow(cells: [
                DataCell(Text(formatDate(t.date))),
                DataCell(Text(t.ref ?? '-')),
                DataCell(ConstrainedBox(constraints: const BoxConstraints(maxWidth: 260), child: Text(t.description, overflow: TextOverflow.ellipsis))),
                DataCell(_SourceBadge(source: t.source)),
                DataCell(Text(formatIDR(t.amount), style: const TextStyle(fontWeight: FontWeight.w600))),
              ])).toList(),
            ),
          ),
          if (recent.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Belum ada transaksi.', style: TextStyle(color: Color(0xFF64748B))))),
        ],
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  final TxSource source;
  const _SourceBadge({required this.source});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;
    IconData icon;
    switch (source) {
      case TxSource.ai:
        bg = const Color(0xFFF5F3FF); fg = const Color(0xFF6D28D9); label = 'ai'; icon = Icons.auto_awesome; break;
      case TxSource.voice:
        bg = const Color(0xFFF0FDFA); fg = const Color(0xFF0F766E); label = 'voice'; icon = Icons.mic; break;
      case TxSource.manual:
        bg = const Color(0xFFF1F5F9); fg = const Color(0xFF475569); label = 'manual'; icon = Icons.edit; break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: fg),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _PositionCard extends StatelessWidget {
  final double cash;
  final double bank;
  final double ar;
  final double ap;
  const _PositionCard({required this.cash, required this.bank, required this.ar, required this.ap});

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value, {Color? valueColor, bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(child: Text(label, style: TextStyle(color: const Color(0xFF475569), fontWeight: bold ? FontWeight.w600 : FontWeight.w400))),
        Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w600, color: valueColor ?? const Color(0xFF0F172A))),
      ]),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Posisi Keuangan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 12),
          row('Kas', formatIDR(cash)),
          row('Bank BCA', formatIDR(bank)),
          row('Piutang Usaha', formatIDR(ar)),
          row('Utang Usaha', formatIDR(ap), valueColor: const Color(0xFFE11D48)),
          const Divider(),
          row('Saldo Kas+Bank', formatIDR(cash + bank), valueColor: const Color(0xFF0F766E), bold: true),
        ]),
      ),
    );
  }
}

class _AiFlowCard extends StatelessWidget {
  final VoidCallback onGoInput;
  const _AiFlowCard({required this.onGoInput});

  @override
  Widget build(BuildContext context) {
    Widget step(String n, String t, String d) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(radius: 12, backgroundColor: const Color(0xFFCCFBF1), child: Text(n, style: const TextStyle(fontSize: 11, color: Color(0xFF115E59), fontWeight: FontWeight.w700))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          Text(d, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        ])),
      ]),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Alur Input AI', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 12),
          step('1', 'Ucapkan/ketik transaksi', 'Contoh: "bayar gaji 6 juta"'),
          step('2', 'AI deteksi akun & nominal', 'Aturan akuntansi diterapkan otomatis'),
          step('3', 'Jurnal seimbang tersimpan', 'Masuk ke data & semua laporan'),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onGoInput,
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: const Text('Coba Input AI'),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF7C3AED)),
            ),
          ),
        ]),
      ),
    );
  }
}
