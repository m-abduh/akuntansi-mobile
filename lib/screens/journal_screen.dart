import 'package:flutter/material.dart';
import '../models/models.dart';
import '../utils/format.dart';

class JournalScreen extends StatelessWidget {
  final List<TransactionEntry> txs;
  final String search;
  final ValueChanged<String> onSearch;
  final void Function(String id) onDelete;
  final Future<void> Function(TransactionEntry tx) onEdit;
  final String periodLabel;
  const JournalScreen({super.key, required this.txs, required this.search, required this.onSearch, required this.onDelete, required this.onEdit, required this.periodLabel});

  @override
  Widget build(BuildContext context) {
    final sorted = [...txs]..sort((a, b) {
      final c = b.date.compareTo(a.date);
      return c != 0 ? c : b.id.compareTo(a.id);
    });
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Jurnal Umum', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('Semua transaksi debit/kredit seimbang. Periode: $periodLabel', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  ]),
                  SizedBox(
                    width: 280,
                    child: TextField(
                      onChanged: onSearch,
                      decoration: InputDecoration(
                        hintText: 'Cari deskripsi/akun/kontak...',
                        prefixIcon: const Icon(Icons.search, size: 18),
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (sorted.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: Text('Belum ada transaksi untuk filter ini.', style: TextStyle(color: Color(0xFF64748B)))),
                )
              else
                ...sorted.map((t) => _JournalTile(tx: t, onDelete: () => onDelete(t.id), onEdit: () => _openEdit(context, t))),
            ]),
          ),
        ),
      ],
    );
  }

  Future<void> _openEdit(BuildContext context, TransactionEntry tx) async {
    final result = await showDialog<TransactionEntry>(
      context: context,
      builder: (ctx) => _EditDialog(tx: tx),
    );
    if (result != null) await onEdit(result);
  }
}

class _JournalTile extends StatelessWidget {
  final TransactionEntry tx;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  const _JournalTile({required this.tx, required this.onDelete, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(10),
        color: Colors.white,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tx.description, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 4),
              Wrap(spacing: 8, runSpacing: 4, children: [
                Text(formatDate(tx.date), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                Text(tx.ref ?? '-', style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                _Badge(source: tx.source),
                if ((tx.contact ?? '').isNotEmpty)
                  Text('(${tx.contact})', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              ]),
            ]),
          ),
          IconButton(tooltip: 'Edit', onPressed: onEdit, icon: const Icon(Icons.edit_outlined, color: Color(0xFF64748B))),
          IconButton(
            tooltip: 'Hapus',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Hapus transaksi?'),
                  content: Text('Hapus "${tx.description}" dari jurnal?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE11D48)), child: const Text('Hapus')),
                  ],
                ),
              );
              if (ok == true) onDelete();
            },
            icon: const Icon(Icons.delete_outline, color: Color(0xFF94A3B8)),
          ),
        ]),
        const SizedBox(height: 8),
        ...tx.lines.map((l) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: l.credit > 0 ? 20 : 0),
                child: Text('${l.accountCode} - ${l.accountName}', style: TextStyle(fontSize: 12, color: l.credit > 0 ? const Color(0xFF475569) : const Color(0xFF0F172A))),
              ),
            ),
            SizedBox(width: 110, child: Text(l.debit > 0 ? formatIDR(l.debit) : '-', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12))),
            SizedBox(width: 110, child: Text(l.credit > 0 ? formatIDR(l.credit) : '-', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12))),
          ]),
        )),
        const Divider(height: 16),
        Row(children: [
          const Expanded(child: Text('Total', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
          SizedBox(width: 110, child: Text(formatIDR(tx.amount), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
          SizedBox(width: 110, child: Text(formatIDR(tx.amount), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
        ]),
      ]),
    );
  }
}

class _EditDialog extends StatefulWidget {
  final TransactionEntry tx;
  const _EditDialog({required this.tx});
  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late TextEditingController date;
  late TextEditingController desc;
  late TextEditingController category;
  late TextEditingController contact;
  late List<JournalLine> lines;
  String? err;

  @override
  void initState() {
    super.initState();
    date = TextEditingController(text: widget.tx.date);
    desc = TextEditingController(text: widget.tx.description);
    category = TextEditingController(text: widget.tx.category);
    contact = TextEditingController(text: widget.tx.contact ?? '');
    lines = widget.tx.lines.map((l) => JournalLine(accountCode: l.accountCode, accountName: l.accountName, debit: l.debit, credit: l.credit)).toList();
  }

  @override
  void dispose() { date.dispose(); desc.dispose(); category.dispose(); contact.dispose(); super.dispose(); }

  String _deriveCategory() {
    JournalLine? main;
    for (final l in lines) { if (l.debit > 0 && l.accountCode != '111' && l.accountCode != '112') { main = l; break; } }
    main ??= lines.where((l) => l.credit > 0 && l.accountCode != '111' && l.accountCode != '112').firstOrNull;
    main ??= lines.isNotEmpty ? lines.first : null;
    final acc = accountMap[main?.accountCode];
    return acc?.name ?? 'Umum';
  }

  void _save() {
    final totalD = lines.fold<double>(0, (s,l)=>s+l.debit);
    final totalC = lines.fold<double>(0, (s,l)=>s+l.credit);
    if (desc.text.trim().isEmpty) { setState(()=>err='Deskripsi wajib diisi.'); return; }
    if (totalD <= 0 || totalD != totalC) { setState(()=>err='Total debit dan kredit harus seimbang.'); return; }
    Navigator.pop(context, TransactionEntry(
      id: widget.tx.id,
      date: date.text.trim(),
      ref: widget.tx.ref,
      description: desc.text.trim(),
      category: _deriveCategory(),
      contact: contact.text.trim().isEmpty ? null : contact.text.trim(),
      source: widget.tx.source,
      lines: lines,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final totalD = lines.fold<double>(0, (s,l)=>s+l.debit);
    final totalC = lines.fold<double>(0, (s,l)=>s+l.credit);
    return AlertDialog(
      title: Text('Edit Jurnal ${widget.tx.ref ?? ""}'),
      content: SizedBox(
        width: 700,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: date, decoration: const InputDecoration(labelText: 'Tanggal (YYYY-MM-DD)')),
            TextField(controller: desc, decoration: const InputDecoration(labelText: 'Deskripsi')),
            TextField(controller: TextEditingController(text: _deriveCategory()), readOnly: true, decoration: const InputDecoration(labelText: 'Kategori (otomatis dari akun)')),
            TextField(controller: contact, decoration: const InputDecoration(labelText: 'Kontak (opsional)')),
            const SizedBox(height: 12),
            ...List.generate(lines.length, (i) {
              final l = lines[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Expanded(
                    flex: 4,
                    child: DropdownButtonFormField<String>(
                      value: accountMap.containsKey(l.accountCode) ? l.accountCode : accounts.first.code,
                      isExpanded: true,
                      items: accounts.map((a) => DropdownMenuItem(value: a.code, child: Text('${a.code} - ${a.name}', overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) { if (v==null) return; final a = accountMap[v]!; setState(()=> lines[i] = JournalLine(accountCode: a.code, accountName: a.name, debit: l.debit, credit: l.credit)); },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: TextFormField(initialValue: l.debit == 0 ? '' : l.debit.toStringAsFixed(0), decoration: const InputDecoration(labelText: 'Debit'), keyboardType: TextInputType.number, onChanged: (v)=> setState(()=> lines[i] = JournalLine(accountCode: l.accountCode, accountName: l.accountName, debit: double.tryParse(v) ?? 0, credit: l.credit)))),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: TextFormField(initialValue: l.credit == 0 ? '' : l.credit.toStringAsFixed(0), decoration: const InputDecoration(labelText: 'Kredit'), keyboardType: TextInputType.number, onChanged: (v)=> setState(()=> lines[i] = JournalLine(accountCode: l.accountCode, accountName: l.accountName, debit: l.debit, credit: double.tryParse(v) ?? 0)))),
                ]),
              );
            }),
            const SizedBox(height: 6),
            Align(alignment: Alignment.centerLeft, child: Text('Total Debit ${formatIDR(totalD)} / Kredit ${formatIDR(totalC)}', style: TextStyle(fontSize: 12, color: totalD==totalC ? const Color(0xFF047857) : const Color(0xFFBE123C)))),
            if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: Color(0xFFBE123C), fontSize: 12))),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: ()=> Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final TxSource source;
  const _Badge({required this.source});
  @override
  Widget build(BuildContext context) {
    Color bg; Color fg; String label; IconData icon;
    switch (source) {
      case TxSource.ai:
        bg = const Color(0xFFF5F3FF); fg = const Color(0xFF6D28D9); label = 'ai'; icon = Icons.auto_awesome; break;
      case TxSource.voice:
        bg = const Color(0xFFF0FDFA); fg = const Color(0xFF0F766E); label = 'voice'; icon = Icons.mic; break;
      case TxSource.manual:
        bg = const Color(0xFFF1F5F9); fg = const Color(0xFF475569); label = 'manual'; icon = Icons.edit; break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11, color: fg),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 10, color: fg, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
