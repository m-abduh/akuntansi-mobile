import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/accounting_service.dart';
import '../utils/format.dart';

class LedgerScreen extends StatelessWidget {
  final List<TransactionEntry> txs;
  final String selectedCode;
  final ValueChanged<String> onSelect;
  final String periodLabel;
  const LedgerScreen({super.key, required this.txs, required this.selectedCode, required this.onSelect, required this.periodLabel});

  @override
  Widget build(BuildContext context) {
    final ledger = ledgerForAccount(selectedCode, txs);
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth > 980;
      final list = Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Pilih Akun', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
          const Divider(height: 1),
          SizedBox(
            height: wide ? 640 : 260,
            child: ListView.builder(
              itemCount: accounts.length,
              itemBuilder: (context, i) {
                final a = accounts[i];
                final bal = accountBalance(a.code, txs);
                final active = a.code == selectedCode;
                return ListTile(
                  dense: true,
                  selected: active,
                  selectedTileColor: const Color(0xFFF0FDFA),
                  title: Text('${a.code}  ${a.name}', style: TextStyle(fontSize: 12, fontWeight: active ? FontWeight.w600 : FontWeight.w500)),
                  subtitle: bal != 0 ? Text(formatIDR(bal), style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))) : null,
                  onTap: () => onSelect(a.code),
                );
              },
            ),
          ),
        ]),
      );

      final detail = Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Buku Besar:  - ', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('Saldo normal:  • ', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Text('Saldo Akhir', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  Text(formatIDR(ledger.endingBalance), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF0F766E))),
                ]),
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
                DataColumn(label: Text('Keterangan')),
                DataColumn(label: Text('Debit'), numeric: true),
                DataColumn(label: Text('Kredit'), numeric: true),
                DataColumn(label: Text('Saldo'), numeric: true),
              ],
              rows: ledger.entries.isEmpty
                  ? const []
                  : ledger.entries.map((e) => DataRow(cells: [
                        DataCell(Text(formatDate(e.date))),
                        DataCell(Text(e.ref ?? '-')),
                        DataCell(ConstrainedBox(constraints: const BoxConstraints(maxWidth: 260), child: Text(e.description, overflow: TextOverflow.ellipsis))),
                        DataCell(Text(e.debit > 0 ? formatIDR(e.debit) : '-')),
                        DataCell(Text(e.credit > 0 ? formatIDR(e.credit) : '-')),
                        DataCell(Text(formatIDR(e.balance), style: const TextStyle(fontWeight: FontWeight.w600))),
                      ])).toList(),
            ),
          ),
          if (ledger.entries.isEmpty)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Belum ada mutasi untuk akun ini.', style: TextStyle(color: Color(0xFF64748B))))),
        ]),
      );

      if (wide) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 300, child: list),
            const SizedBox(width: 16),
            Expanded(child: detail),
          ]),
        );
      }
      return ListView(padding: const EdgeInsets.all(16), children: [list, const SizedBox(height: 16), detail]);
    });
  }
}
