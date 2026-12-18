import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/models.dart';

const String kApiBase = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3001');

class ApiService {
  final String base;
  ApiService({this.base = kApiBase});

  Uri _u(String path) => Uri.parse('$base$path');

  Future<List<TransactionEntry>> getTransactions() async {
    final r = await http.get(_u('/transactions'));
    if (r.statusCode != 200) throw Exception('Gagal memuat transaksi');
    final list = jsonDecode(r.body) as List;
    return list.map((e) => TransactionEntry.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<TransactionEntry> createTransaction(TransactionEntry tx) async {
    final r = await http.post(_u('/transactions'), headers: {'Content-Type': 'application/json'}, body: jsonEncode(tx.toJson()));
    if (r.statusCode >= 400) throw Exception('Gagal menyimpan');
    return TransactionEntry.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  }

  Future<TransactionEntry> updateTransaction(TransactionEntry tx) async {
    final r = await http.put(_u('/transactions/' + tx.id), headers: {'Content-Type': 'application/json'}, body: jsonEncode(tx.toJson()));
    if (r.statusCode >= 400) throw Exception('Gagal mengubah');
    return TransactionEntry.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  }

  Future<void> deleteTransaction(String id) async {
    await http.delete(_u('/transactions/$id'));
  }

  Future<List<Contact>> getContacts() async {
    final r = await http.get(_u('/contacts'));
    if (r.statusCode != 200) throw Exception('Gagal memuat kontak');
    final list = jsonDecode(r.body) as List;
    return list.map((e) => Contact.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Map<String, dynamic>> parseAi(String text) async {
    final r = await http.post(_u('/ai/parse'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'text': text}));
    return jsonDecode(r.body) as Map<String, dynamic>;
  }
}
