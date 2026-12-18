import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/accounting_service.dart';
import '../utils/format.dart';

class ContactsScreen extends StatelessWidget {
  final List<TransactionEntry> txs;
  final List<Contact> contacts;
  const ContactsScreen({super.key, required this.txs, required this.contacts});

  @override
  Widget build(BuildContext context) {
    final ar = receivables(txs);
    final ap = payables(txs);
    final arTotal = ar.fold(0.0, (s, r) => s + r.balance);
    final apTotal = ap.fold(0.0, (s, r) => s + r.balance);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth > 900;
          final left = Card(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Daftar Kontak', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  SizedBox(height: 4),
                  Text('Customer & supplier.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ]),
              ),
              const Divider(height: 1),
              ...contacts.map((c) => ListTile(
                title: Text(c.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                subtitle: Text(c.phone ?? '-', style: const TextStyle(fontSize: 12)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.type == 'customer' ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    c.type,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.type == 'customer' ? const Color(0xFF047857) : const Color(0xFFB45309)),
                  ),
                ),
              )),
              const SizedBox(height: 8),
            ]),
          );

          final right = Column(children: [
            _balanceCard(title: 'Piutang Usaha (Aging Ringkas)', subtitle: 'Saldo piutang per kontak berdasarkan jurnal.', rows: ar, total: arTotal, totalColor: const Color(0xFF0F766E), empty: 'Tidak ada piutang outstanding.'),
            const SizedBox(height: 16),
            _balanceCard(title: 'Utang Usaha', subtitle: 'Saldo utang per kontak berdasarkan jurnal.', rows: ap, total: apTotal, totalColor: const Color(0xFFE11D48), empty: 'Tidak ada utang outstanding.'),
          ]);

          if (wide) {
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 340, child: left),
              const SizedBox(width: 16),
              Expanded(child: right),
            ]);
          }
          return Column(children: [left, const SizedBox(height: 16), right]);
        }),
      ],
    );
  }

  Widget _balanceCard({required String title, required String subtitle, required List<NamedBalance> rows, required double total, required Color totalColor, required String empty}) {
    return Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('Total', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              Text(formatIDR(total), style: TextStyle(fontWeight: FontWeight.w700, color: totalColor)),
            ]),
          ]),
        ),
        const Divider(height: 1),
        if (rows.isEmpty)
          Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(empty, style: const TextStyle(color: Color(0xFF64748B), fontSize: 13))))
        else
          ...rows.map((r) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              Expanded(child: Text(r.name, style: const TextStyle(fontSize: 13))),
              Text(formatIDR(r.balance), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ]),
          )),
        const SizedBox(height: 4),
      ]),
    );
  }
}
