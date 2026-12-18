import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/accounting_service.dart';
import '../utils/format.dart';

class AccountsScreen extends StatelessWidget {
  final List<TransactionEntry> txs;
  const AccountsScreen({super.key, required this.txs});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Daftar Akun (Chart of Accounts)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                SizedBox(height: 4),
                Text('Akun standar bisnis jasa/dagang. Saldo dihitung dari jurnal periode terpilih.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              ]),
            ),
            const Divider(height: 1),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: MaterialStateProperty.all(const Color(0xFFF8FAFC)),
                columns: const [
                  DataColumn(label: Text('Kode')),
                  DataColumn(label: Text('Nama Akun')),
                  DataColumn(label: Text('Tipe')),
                  DataColumn(label: Text('Subgrup')),
                  DataColumn(label: Text('Normal')),
                  DataColumn(label: Text('Saldo'), numeric: true),
                ],
                rows: accounts.map((a) {
                  final bal = accountBalance(a.code, txs);
                  return DataRow(cells: [
                    DataCell(Text(a.code, style: const TextStyle(fontFamily: 'monospace'))),
                    DataCell(Text(a.name)),
                    DataCell(Text(a.type.name)),
                    DataCell(Text(a.subgroup)),
                    DataCell(Text(a.normal)),
                    DataCell(Text(bal != 0 ? formatIDR(bal) : '-', style: TextStyle(fontWeight: bal != 0 ? FontWeight.w600 : FontWeight.w400, color: bal != 0 ? const Color(0xFF0F172A) : const Color(0xFF94A3B8)))),
                  ]);
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
          ]),
        ),
      ],
    );
  }
}
