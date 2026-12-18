import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/format.dart';
import 'dashboard_screen.dart';
import 'transaction_screen.dart';
import 'journal_screen.dart';
import 'ledger_screen.dart';
import 'reports_screen.dart';
import 'contacts_screen.dart';
import 'accounts_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _api = ApiService();
  int _index = 0;
  List<TransactionEntry> _txs = [];
  List<Contact> _contacts = [];
  String _period = '2026-12';
  String _search = '';
  String _ledgerAccount = '111';
  final List<Map<String, dynamic>> _aiLog = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([_api.getTransactions(), _api.getContacts()]);
      setState(() {
        _txs = results[0] as List<TransactionEntry>;
        _contacts = results[1] as List<Contact>;
      });
    } catch (e) {
      setState(() {
        _error = 'Gagal konek ke server: $e';
        _txs = [];
        _contacts = [];
      });
    } finally {
      setState(() { _loading = false; });
    }
  }

  List<TransactionEntry> get _filteredTxs {
    final byPeriod = _txs.where((t) => inPeriod(t.date, _period)).toList();
    if (_search.trim().isEmpty) return byPeriod;
    final q = _search.toLowerCase();
    return byPeriod.where((t) {
      return t.description.toLowerCase().contains(q) ||
          (t.ref ?? '').toLowerCase().contains(q) ||
          (t.contact ?? '').toLowerCase().contains(q) ||
          t.lines.any((l) => l.accountName.toLowerCase().contains(q) || l.accountCode.contains(q));
    }).toList();
  }

  List<TransactionEntry> get _reportTxs => _txs.where((t) => inPeriod(t.date, _period)).toList();

  List<String> get _periods {
    final set = <String>{'2026-12'};
    for (final t in _txs) {
      if (t.date.length >= 7) set.add(t.date.substring(0, 7));
    }
    final list = set.toList()..sort();
    return list.reversed.toList();
  }

  String get _periodLabel => _period == 'all' ? 'Semua Periode' : monthLabel('$_period-01');

  Future<void> _addTransaction(TransactionEntry tx) async {
    try {
      final saved = await _api.createTransaction(tx);
      setState(() { _txs = [..._txs, saved]; });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal simpan: $e')));
    }
  }

  Future<void> _deleteTransaction(String id) async {
    try {
      await _api.deleteTransaction(id);
      setState(() { _txs = _txs.where((t) => t.id != id).toList(); });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal hapus: $e')));
    }
  }

  Future<void> _editTransaction(TransactionEntry tx) async {
    try {
      final saved = await _api.updateTransaction(tx);
      setState(() { _txs = _txs.map((t) => t.id == saved.id ? saved : t).toList(); });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal update: $e')));
    }
  }



  void _addAiLog(String text, bool ok) {
    setState(() {
      _aiLog.insert(0, {
        'time': TimeOfDay.now().format(context),
        'text': text,
        'ok': ok,
      });
      if (_aiLog.length > 8) _aiLog.removeRange(8, _aiLog.length);
    });
  }

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final filtered = _filteredTxs;
    final reportTxs = _reportTxs;
    final pages = [
      DashboardScreen(
        txs: reportTxs,
        recent: ([...filtered]..sort((a, b) {
          final c = b.date.compareTo(a.date);
          return c != 0 ? c : b.id.compareTo(a.id);
        })).take(8).toList(),
        periodLabel: _periodLabel,
        onGoJournal: () => _goTo(2),
        onGoInput: () => _goTo(1),
      ),
      TransactionScreen(
        onSave: _addTransaction,
        onAiLog: _addAiLog,
        aiLog: _aiLog,
        onSaved: () => _goTo(2),
      ),
      JournalScreen(
        txs: filtered,
        search: _search,
        onSearch: (v) => setState(() => _search = v),
        onDelete: _deleteTransaction,
        onEdit: _editTransaction,
        periodLabel: _periodLabel,
      ),
      LedgerScreen(
        txs: reportTxs,
        selectedCode: _ledgerAccount,
        onSelect: (code) => setState(() => _ledgerAccount = code),
        periodLabel: _periodLabel,
      ),
      ReportsScreen(
        txs: reportTxs,
        periodLabel: _periodLabel,
      ),
      ContactsScreen(txs: reportTxs, contacts: _contacts),
      AccountsScreen(txs: reportTxs),
    ];

    final titles = [
      'Dashboard',
      'Input Transaksi (AI)',
      'Jurnal Umum',
      'Buku Besar',
      'Laporan Keuangan',
      'Kontak & Piutang/Utang',
      'Daftar Akun (COA)',
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 980;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titles[_index], style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
                Text('${_txs.length} transaksi • ${_error ?? "API: $kApiBase"}',
                    style: TextStyle(fontSize: 12, color: _error != null ? Colors.red : const Color(0xFF64748B))),
              ],
            ),
            actions: [
              IconButton(tooltip: 'Muat ulang', onPressed: _load, icon: const Icon(Icons.refresh)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: DropdownButtonHideUnderline(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButton<String>(
                      value: _periods.contains(_period) ? _period : '2026-12',
                      icon: const Icon(Icons.calendar_today, size: 16),
                      items: [
                        ..._periods.map((p) => DropdownMenuItem(value: p, child: Text(monthLabel('$p-01'), style: const TextStyle(fontSize: 13)))),
                        const DropdownMenuItem(value: 'all', child: Text('Semua Periode', style: TextStyle(fontSize: 13))),
                      ],
                      onChanged: (v) => setState(() => _period = v ?? '2026-12'),
                    ),
                  ),
                ),
              ),

            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: const Color(0xFFE2E8F0)),
            ),
          ),
          drawer: wide ? null : Drawer(
            child: _NavList(index: _index, onSelect: (i) { Navigator.pop(context); _goTo(i); } , apiBase: kApiBase),
          ),
          body: Row(
            children: [
              if (wide)
                Container(
                  width: 280,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(right: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: _NavList(index: _index, onSelect: _goTo, apiBase: kApiBase),
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: KeyedSubtree(key: ValueKey(_index), child: pages[_index]),
                ),
              ),
            ],
          ),
          floatingActionButton: _index == 1
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _goTo(1),
                  icon: const Icon(Icons.mic),
                  label: const Text('Input AI'),
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                ),
        );
      },
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}

class _NavList extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final String apiBase;
  const _NavList({required this.index, required this.onSelect, required this.apiBase});

  @override
  Widget build(BuildContext context) {
    final items = const [
      _NavItem(Icons.dashboard_rounded, 'Dashboard'),
      _NavItem(Icons.auto_awesome, 'Input Transaksi (AI)'),
      _NavItem(Icons.menu_book_rounded, 'Jurnal Umum'),
      _NavItem(Icons.account_balance_wallet_rounded, 'Buku Besar'),
      _NavItem(Icons.bar_chart_rounded, 'Laporan Keuangan'),
      _NavItem(Icons.people_alt_rounded, 'Kontak & Piutang/Utang'),
      _NavItem(Icons.account_tree_rounded, 'Daftar Akun (COA)'),
    ];
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(color: const Color(0xFF0F766E), borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: const Text('A', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Akuntansi AI', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text('Voice to Journal', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  ]),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final selected = i == index;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ListTile(
                    dense: true,
                    selected: selected,
                    selectedTileColor: const Color(0xFFF0FDFA),
                    selectedColor: const Color(0xFF115E59),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    leading: Icon(items[i].icon, size: 20),
                    title: Text(items[i].label, style: TextStyle(fontSize: 13, fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
                    onTap: () => onSelect(i),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

