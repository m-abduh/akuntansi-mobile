import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/services/ai_parser.dart';
import 'package:mobile/services/accounting_service.dart';
import 'package:mobile/models/models.dart';

void main() {
  test('parseVoiceCommand parses expense command', () {
    final res = parseVoiceCommand('Bayar gaji 6 juta');
    expect(res.ok, true);
    expect(res.transaction, isNotNull);
    expect(res.transaction!.lines.length, 2);
    expect(res.transaction!.lines[0].debit, 6000000);
    expect(res.transaction!.lines[1].credit, 6000000);
    expect(res.transaction!.lines[0].accountName, 'Beban Gaji');
  });

  test('parseVoiceCommand detects bank method', () {
    final res = parseVoiceCommand('Bayar internet 450 ribu via bank');
    expect(res.ok, true);
    expect(res.transaction!.lines[1].accountName, 'Bank BCA');
  });

  test('nextRef increments from existing refs', () {
    final txs = [
      TransactionEntry(id: 't1', date: '2026-04-01', ref: 'JU-001', description: 'A', category: 'X', lines: const [], source: TxSource.manual),
      TransactionEntry(id: 't2', date: '2026-04-02', ref: 'JU-020', description: 'B', category: 'X', lines: const [], source: TxSource.manual),
    ];
    expect(nextRef(txs), 'JU-021');
  });
}
