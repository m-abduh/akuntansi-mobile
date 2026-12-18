import '../models/models.dart';

class IncomeStatement {
  final List<MapEntry<Account, double>> revenue;
  final List<MapEntry<Account, double>> expense;
  final double totalRevenue;
  final double totalExpense;
  final double netIncome;
  const IncomeStatement(this.revenue, this.expense, this.totalRevenue, this.totalExpense, this.netIncome);
}

class BalanceSheet {
  final List<MapEntry<Account, double>> assets;
  final List<MapEntry<Account, double>> liabilities;
  final List<MapEntry<Account, double>> equityBase;
  final double prive;
  final double netIncome;
  final double totalAssets;
  final double totalLiabilities;
  final double totalEquity;
  const BalanceSheet(this.assets, this.liabilities, this.equityBase, this.prive, this.netIncome, this.totalAssets, this.totalLiabilities, this.totalEquity);
}

class CashFlowItem {
  final String date;
  final String desc;
  final double amount;
  const CashFlowItem(this.date, this.desc, this.amount);
}

class CashFlow {
  final double operating;
  final double investing;
  final double financing;
  final double net;
  final List<CashFlowItem> operatingItems;
  final List<CashFlowItem> investingItems;
  final List<CashFlowItem> financingItems;
  const CashFlow(this.operating, this.investing, this.financing, this.net, this.operatingItems, this.investingItems, this.financingItems);
}

class TrialBalanceRow {
  final Account account;
  final double debit;
  final double credit;
  final double balance;
  const TrialBalanceRow(this.account, this.debit, this.credit, this.balance);
}

class TrialBalance {
  final List<TrialBalanceRow> rows;
  final double totalDebit;
  final double totalCredit;
  const TrialBalance(this.rows, this.totalDebit, this.totalCredit);
}

class LedgerEntry {
  final String date;
  final String? ref;
  final String description;
  final double debit;
  final double credit;
  final double balance;
  const LedgerEntry(this.date, this.ref, this.description, this.debit, this.credit, this.balance);
}

class LedgerResult {
  final Account? account;
  final List<LedgerEntry> entries;
  final double endingBalance;
  const LedgerResult(this.account, this.entries, this.endingBalance);
}

class EquityChanges {
  final String periodLabel;
  final double modalAwal;
  final double additional;
  final double netIncome;
  final double prive;
  final double ending;
  const EquityChanges(this.periodLabel, this.modalAwal, this.additional, this.netIncome, this.prive, this.ending);
}

class NamedBalance {
  final String name;
  final double balance;
  const NamedBalance(this.name, this.balance);
}

double accountBalance(String code, List<TransactionEntry> txs) {
  final acc = accountMap[code];
  if (acc == null) return 0;
  double debit = 0, credit = 0;
  for (final t in txs) {
    for (final l in t.lines) {
      if (l.accountCode == code) {
        debit += l.debit;
        credit += l.credit;
      }
    }
  }
  return acc.normal == 'debit' ? debit - credit : credit - debit;
}

double sumByType(AccountType type, List<TransactionEntry> txs) {
  return accounts.where((a) => a.type == type).fold(0.0, (s, a) => s + accountBalance(a.code, txs));
}

IncomeStatement incomeStatement(List<TransactionEntry> txs) {
  final revenue = accounts
      .where((a) => a.type == AccountType.revenue)
      .map((a) => MapEntry(a, accountBalance(a.code, txs)))
      .where((e) => e.value != 0)
      .toList();
  final expense = accounts
      .where((a) => a.type == AccountType.expense)
      .map((a) => MapEntry(a, accountBalance(a.code, txs)))
      .where((e) => e.value != 0)
      .toList();
  final totalRevenue = revenue.fold(0.0, (s, e) => s + e.value);
  final totalExpense = expense.fold(0.0, (s, e) => s + e.value);
  return IncomeStatement(revenue, expense, totalRevenue, totalExpense, totalRevenue - totalExpense);
}

BalanceSheet balanceSheet(List<TransactionEntry> txs) {
  final assets = accounts
      .where((a) => a.type == AccountType.asset)
      .map((a) => MapEntry(a, accountBalance(a.code, txs)))
      .where((e) => e.value != 0)
      .toList();
  final liabilities = accounts
      .where((a) => a.type == AccountType.liability)
      .map((a) => MapEntry(a, accountBalance(a.code, txs)))
      .where((e) => e.value != 0)
      .toList();
  final equityBase = accounts
      .where((a) => a.type == AccountType.equity && a.code != '312')
      .map((a) => MapEntry(a, accountBalance(a.code, txs)))
      .toList();
  final prive = accountBalance('312', txs);
  final netIncome = incomeStatement(txs).netIncome;
  final totalAssets = assets.fold(0.0, (s, e) => s + e.value);
  final totalLiabilities = liabilities.fold(0.0, (s, e) => s + e.value);
  final totalEquity = equityBase.fold(0.0, (s, e) => s + e.value) + netIncome - prive;
  return BalanceSheet(assets, liabilities, equityBase, prive, netIncome, totalAssets, totalLiabilities, totalEquity);
}

CashFlow cashFlow(List<TransactionEntry> txs) {
  const cashCodes = ['111', '112'];
  double operating = 0, investing = 0, financing = 0;
  final opItems = <CashFlowItem>[];
  final invItems = <CashFlowItem>[];
  final finItems = <CashFlowItem>[];
  for (final t in txs) {
    double cashDelta = 0;
    for (final l in t.lines) {
      if (cashCodes.contains(l.accountCode)) cashDelta += l.debit - l.credit;
    }
    if (cashDelta == 0) continue;
    final codes = t.lines.map((l) => l.accountCode).toList();
    bool has(List<String> set) => codes.any((c) => set.contains(c));
    final item = CashFlowItem(t.date, t.description, cashDelta);
    if (has(['311', '312', '221'])) {
      financing += cashDelta;
      finItems.add(item);
    } else if (has(['121', '122', '123'])) {
      investing += cashDelta;
      invItems.add(item);
    } else {
      operating += cashDelta;
      opItems.add(item);
    }
  }
  return CashFlow(operating, investing, financing, operating + investing + financing, opItems, invItems, finItems);
}

TrialBalance trialBalance(List<TransactionEntry> txs) {
  final rows = <TrialBalanceRow>[];
  for (final a in accounts) {
    double debit = 0, credit = 0;
    for (final t in txs) {
      for (final l in t.lines) {
        if (l.accountCode == a.code) {
          debit += l.debit;
          credit += l.credit;
        }
      }
    }
    final bal = a.normal == 'debit' ? debit - credit : credit - debit;
    final debitBal = a.normal == 'debit' ? (bal > 0 ? bal : 0.0) : (bal < 0 ? bal.abs() : 0.0);
    final creditBal = a.normal == 'credit' ? (bal > 0 ? bal : 0.0) : (bal < 0 ? bal.abs() : 0.0);
    if (debit != 0 || credit != 0 || bal != 0) {
      rows.add(TrialBalanceRow(a, debitBal, creditBal, bal));
    }
  }
  final totalDebit = rows.fold(0.0, (s, r) => s + r.debit);
  final totalCredit = rows.fold(0.0, (s, r) => s + r.credit);
  return TrialBalance(rows, totalDebit, totalCredit);
}

LedgerResult ledgerForAccount(String code, List<TransactionEntry> txs) {
  final acc = accountMap[code];
  final entries = <LedgerEntry>[];
  double balance = 0;
  final sorted = [...txs]..sort((a, b) {
    final c = a.date.compareTo(b.date);
    return c != 0 ? c : a.id.compareTo(b.id);
  });
  for (final t in sorted) {
    for (final l in t.lines) {
      if (l.accountCode != code) continue;
      final delta = (acc?.normal == 'debit') ? (l.debit - l.credit) : (l.credit - l.debit);
      balance += delta;
      entries.add(LedgerEntry(t.date, t.ref, t.description, l.debit, l.credit, balance));
    }
  }
  return LedgerResult(acc, entries, balance);
}

EquityChanges equityChanges(List<TransactionEntry> txs, String periodLabel) {
  final modalAll = accountBalance('311', txs);
  final netIncome = incomeStatement(txs).netIncome;
  final prive = accountBalance('312', txs);
  final ending = modalAll + netIncome - prive;
  return EquityChanges(periodLabel, modalAll, 0, netIncome, prive, ending);
}

List<NamedBalance> receivables(List<TransactionEntry> txs) {
  final map = <String, double>{};
  for (final t in txs) {
    for (final l in t.lines) {
      if (l.accountCode == '113') {
        final name = t.contact ?? 'Umum';
        map[name] = (map[name] ?? 0) + (l.debit - l.credit);
      }
    }
  }
  return map.entries
      .where((e) => e.value > 0)
      .map((e) => NamedBalance(e.key, e.value))
      .toList();
}

List<NamedBalance> payables(List<TransactionEntry> txs) {
  final map = <String, double>{};
  for (final t in txs) {
    for (final l in t.lines) {
      if (l.accountCode == '211') {
        final name = t.contact ?? 'Umum';
        map[name] = (map[name] ?? 0) + (l.credit - l.debit);
      }
    }
  }
  return map.entries
      .where((e) => e.value > 0)
      .map((e) => NamedBalance(e.key, e.value))
      .toList();
}

String nextRef(List<TransactionEntry> txs) {
  int maxN = 0;
  for (final t in txs) {
    final m = RegExp(r'(\d+)').firstMatch(t.ref ?? '');
    if (m != null) {
      final n = int.tryParse(m.group(1)!) ?? 0;
      if (n > maxN) maxN = n;
    }
  }
  final n = maxN + 1;
  return 'JU-${n.toString().padLeft(3, '0')}';
}
