import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../models/models.dart';
import '../services/ai_parser.dart';
import '../services/api_service.dart';
import '../utils/format.dart';

class TransactionScreen extends StatefulWidget {
  final void Function(TransactionEntry tx) onSave;
  final void Function(String text, bool ok) onAiLog;
  final List<Map<String, dynamic>> aiLog;
  final VoidCallback onSaved;
  const TransactionScreen({super.key, required this.onSave, required this.onAiLog, required this.aiLog, required this.onSaved});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final _api = ApiService();
  final _cmd = TextEditingController();
  ParseResult? _result;
  bool _loadingAi = false;

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechReady = false;
  bool _listening = false;
  bool _voiceHandled = false;

  final _date = TextEditingController(text: todayISO());
  final _desc = TextEditingController();
  final _contact = TextEditingController();
  final _amount = TextEditingController();
  String _debit = '111';
  String _credit = '411';
  String? _manualError;

  @override
  void dispose() {
    _cmd.dispose();
    _date.dispose();
    _desc.dispose();
    _contact.dispose();
    _amount.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggleListen() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      if (!_voiceHandled && _cmd.text.trim().isNotEmpty) {
        _voiceHandled = true;
        await _process();
      }
      return;
    }
    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'notListening' || status == 'done') {
            setState(() => _listening = false);
            if (!_voiceHandled && _cmd.text.trim().isNotEmpty && !_loadingAi) {
              _voiceHandled = true;
              _process();
            }
          }
        },
        onError: (e) {
          if (!mounted) return;
          setState(() => _listening = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Voice error: ${e.errorMsg}')));
        },
      );
    }
    if (!_speechReady) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Speech recognition tidak tersedia di perangkat/browser ini.')));
      return;
    }
    _voiceHandled = false;
    setState(() => _listening = true);
    await _speech.listen(
      localeId: 'id_ID',
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _cmd.text = result.recognizedWords;
          _cmd.selection = TextSelection.fromPosition(TextPosition(offset: _cmd.text.length));
        });
        if (result.finalResult && result.recognizedWords.trim().isNotEmpty && !_voiceHandled) {
          _voiceHandled = true;
          _speech.stop();
          setState(() => _listening = false);
          _process();
        }
      },
    );
  }

  Future<void> _process() async {
    final text = _cmd.text.trim();
    if (text.isEmpty) return;
    setState(() => _loadingAi = true);
    ParseResult res;
    try {
      final r = await _api.parseAi(text);
      // fallback to local parser when server has no GROQ key / fails
      final exp = (r['explanation'] ?? '').toString();
      if (r['ok'] != true && exp.contains('GROQ_API_KEY')) {
        res = parseVoiceCommand(text);
      } else if (r.containsKey('ok')) {
        final txJson = r['transaction'];
        res = ParseResult(
          ok: r['ok'] == true,
          explanation: (r['explanation'] ?? '').toString(),
          confidence: ((r['confidence'] ?? 0) as num).toDouble(),
          detected: {
            'amount': txJson is Map ? (txJson['lines'] is List ? '' : '') : '',
            'method': '',
            'kind': txJson is Map ? (txJson['category'] ?? '').toString() : '',
            'contact': txJson is Map ? (txJson['contact'] ?? '').toString() : '',
          },
          transaction: txJson is Map<String, dynamic>
              ? TransactionEntry.fromJson(txJson)
              : (txJson is Map ? TransactionEntry.fromJson(Map<String, dynamic>.from(txJson)) : null),
        );
      } else {
        res = parseVoiceCommand(text);
      }
    } catch (_) {
      res = parseVoiceCommand(text);
    }
    if (!mounted) return;
    setState(() { _result = res; _loadingAi = false; });
    widget.onAiLog(text, res.ok);
  }

  void _confirmAi() {
    final tx = _result?.transaction;
    if (tx == null) return;
    widget.onSave(tx);
    setState(() {
      _result = ParseResult(
        ok: true,
        explanation: 'Tersimpan ke jurnal. Jurnal debit/kredit seimbang telah masuk ke server.',
        confidence: 1,
        detected: _result!.detected,
        transaction: _result!.transaction,
      );
      _cmd.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaksi berhasil disimpan ke jurnal.')));
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) widget.onSaved();
    });
  }

  void _saveManual() {
    final amount = double.tryParse(_amount.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (_desc.text.trim().isEmpty) {
      setState(() => _manualError = 'Deskripsi wajib diisi.');
      return;
    }
    if (amount <= 0) {
      setState(() => _manualError = 'Nominal tidak valid.');
      return;
    }
    if (_debit == _credit) {
      setState(() => _manualError = 'Akun debit dan kredit tidak boleh sama.');
      return;
    }
    final da = accountMap[_debit];
    final ca = accountMap[_credit];
    if (da == null || ca == null) {
      setState(() => _manualError = 'Akun tidak valid.');
      return;
    }
    final tx = TransactionEntry(
      id: '',
      date: _date.text.trim().isEmpty ? todayISO() : _date.text.trim(),
      description: _desc.text.trim(),
      category: (accountMap[_debit]?.name ?? 'Umum'),
      contact: _contact.text.trim().isEmpty ? null : _contact.text.trim(),
      source: TxSource.manual,
      lines: [
        JournalLine(accountCode: da.code, accountName: da.name, debit: amount, credit: 0),
        JournalLine(accountCode: ca.code, accountName: ca.name, debit: 0, credit: amount),
      ],
    );
    widget.onSave(tx);
    setState(() {
      _manualError = null;
      _desc.clear();
      _amount.clear();
      _contact.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaksi manual tersimpan.')));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth > 900;
          final left = _aiCard();
          final right = Column(children: [_manualCard(), const SizedBox(height: 16), _logCard()]);
          if (wide) {
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: left),
              const SizedBox(width: 16),
              Expanded(child: right),
            ]);
          }
          return Column(children: [left, const SizedBox(height: 16), right]);
        }),
      ],
    );
  }

  Widget _aiCard() {
    final examples = [
      'Bayar gaji 6 juta',
      'Terima pendapatan jasa 2.500.000 dari PT Maju Jaya',
      'Beli perlengkapan 300 ribu',
      'Bayar listrik 750 ribu',
      'Setor modal 10 juta',
      'Bayar internet 450 ribu via bank',
      'Terima piutang 5 juta dari CV Sinar Abadi',
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.auto_awesome, color: Color(0xFF7C3AED), size: 20),
            SizedBox(width: 8),
            Expanded(child: Text('Input Suara/Teks + AI ke Jurnal', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 4),
          const Text('Ketik perintah transaksi, AI (Groq via server) akan mengkonversi ke jurnal debit/kredit otomatis. Fallback ke parser lokal jika server/Groq tidak tersedia.',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          const SizedBox(height: 12),
          TextField(
            controller: _cmd,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Contoh: "Bayar gaji karyawan 6 juta lewat bank"',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              suffixIcon: IconButton(
                tooltip: _listening ? 'Stop' : 'Voice to text',
                onPressed: _loadingAi ? null : _toggleListen,
                icon: Icon(_listening ? Icons.mic : Icons.mic_none, color: _listening ? const Color(0xFFE11D48) : const Color(0xFF64748B)),
              ),
            ),
          ),
          if (_listening)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Mendengarkan... (bahasa Indonesia)', style: TextStyle(fontSize: 12, color: Color(0xFFE11D48))),
            ),
          const SizedBox(height: 10),
          Row(children: [
            FilledButton.icon(
              onPressed: _loadingAi ? null : _process,
              icon: _loadingAi ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.auto_awesome, size: 18),
              label: Text(_loadingAi ? 'Memproses...' : 'Proses dengan AI'),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF7C3AED)),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _loadingAi ? null : _toggleListen,
              icon: Icon(_listening ? Icons.stop : Icons.mic),
              label: Text(_listening ? 'Stop' : 'Suara'),
            ),
            const SizedBox(width: 8),
            IconButton(tooltip: 'Reset', onPressed: () { _cmd.clear(); setState(() => _result = null); }, icon: const Icon(Icons.refresh)),
          ]),
          if (_result != null) ...[
            const SizedBox(height: 14),
            _resultCard(_result!),
          ],
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),
          const Text('Contoh perintah cepat:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B))),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: examples.map((s) => ActionChip(
              label: Text(s, style: const TextStyle(fontSize: 11)),
              onPressed: () {
                _cmd.text = s;
                final res = parseVoiceCommand(s);
                setState(() => _result = res);
                widget.onAiLog(s, res.ok);
              },
            )).toList(),
          ),
        ]),
      ),
    );
  }

  Widget _resultCard(ParseResult r) {
    final ok = r.ok;
    final bg = ok ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB);
    final border = ok ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A);
    final fg = ok ? const Color(0xFF065F46) : const Color(0xFF92400E);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, border: Border.all(color: border), borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(ok ? Icons.check_circle : Icons.warning_amber_rounded, color: fg, size: 18),
          const SizedBox(width: 8),
          Text(ok ? 'Hasil Konversi AI' : 'Perlu klarifikasi', style: TextStyle(fontWeight: FontWeight.w600, color: fg)),
        ]),
        const SizedBox(height: 6),
        Text(r.explanation, style: TextStyle(fontSize: 13, color: fg)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _pill('Nominal', r.detected['amount']?.isNotEmpty == true ? r.detected['amount']! : '-'),
          _pill('Metode', r.detected['method'] ?? '-'),
          _pill('Jenis', r.detected['kind'] ?? '-'),
          if ((r.detected['contact'] ?? '').isNotEmpty) _pill('Kontak', r.detected['contact']!),
        ]),
        if (ok && r.transaction != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.75), borderRadius: BorderRadius.circular(8), border: Border.all(color: border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Deskripsi: ${r.transaction!.description}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text('Tanggal: ${r.transaction!.date}   Kategori: ${r.transaction!.category}', style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
              const SizedBox(height: 8),
              ...r.transaction!.lines.map((l) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Expanded(child: Text('${l.accountCode} - ${l.accountName}', style: TextStyle(fontSize: 12, color: l.credit > 0 ? const Color(0xFF475569) : const Color(0xFF0F172A)))),
                  SizedBox(width: 90, child: Text(l.debit > 0 ? formatIDR(l.debit) : '-', textAlign: TextAlign.right, style: const TextStyle(fontSize: 11))),
                  SizedBox(width: 90, child: Text(l.credit > 0 ? formatIDR(l.credit) : '-', textAlign: TextAlign.right, style: const TextStyle(fontSize: 11))),
                ]),
              )),
              const Divider(),
              Row(children: [
                const Expanded(child: Text('Total', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
                SizedBox(width: 90, child: Text(formatIDR(r.transaction!.amount), textAlign: TextAlign.right, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
                SizedBox(width: 90, child: Text(formatIDR(r.transaction!.amount), textAlign: TextAlign.right, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600))),
              ]),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _confirmAi,
                icon: const Icon(Icons.check_circle, size: 18),
                label: const Text('Simpan ke Jurnal & Laporan'),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF047857)),
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _pill(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(6), border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Text('$label: $value', style: const TextStyle(fontSize: 11, color: Color(0xFF334155))),
    );
  }

  Widget _manualCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.add_circle_outline, color: Color(0xFF0F766E), size: 20),
            SizedBox(width: 8),
            Expanded(child: Text('Input Manual (Jurnal Cepat)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 4),
          const Text('Pilih akun debit/kredit langsung. Tetap masuk ke jurnal dan semua laporan.',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: TextField(controller: _date, decoration: const InputDecoration(labelText: 'Tanggal (YYYY-MM-DD)', border: OutlineInputBorder(), isDense: true))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: _amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nominal (Rp)', border: OutlineInputBorder(), isDense: true))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: TextField(controller: _desc, decoration: const InputDecoration(labelText: 'Deskripsi', border: OutlineInputBorder(), isDense: true))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: _contact, decoration: const InputDecoration(labelText: 'Kontak (opsional)', border: OutlineInputBorder(), isDense: true))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _accountDropdown('Akun Debit', _debit, (v) => setState(() => _debit = v))),
            const SizedBox(width: 10),
            Expanded(child: _accountDropdown('Akun Kredit', _credit, (v) => setState(() => _credit = v))),
          ]),
          if (_manualError != null) ...[
            const SizedBox(height: 8),
            Text(_manualError!, style: const TextStyle(color: Color(0xFFE11D48), fontSize: 12)),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _saveManual,
            icon: const Icon(Icons.save, size: 18),
            label: const Text('Simpan Transaksi'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
          ),
        ]),
      ),
    );
  }

  Widget _accountDropdown(String label, String value, ValueChanged<String> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
      items: accounts.map((a) => DropdownMenuItem(value: a.code, child: Text('${a.code} - ${a.name}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)))).toList(),
      onChanged: (v) { if (v != null) onChanged(v); },
    );
  }

  Widget _logCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.history, size: 18, color: Color(0xFF64748B)),
            SizedBox(width: 8),
            Text('Log Konversi AI (sesi ini)', style: TextStyle(fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 10),
          if (widget.aiLog.isEmpty)
            const Text('Belum ada perintah diproses.', style: TextStyle(fontSize: 13, color: Color(0xFF64748B)))
          else
            ...widget.aiLog.map((l) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(margin: const EdgeInsets.only(top: 5), width: 8, height: 8, decoration: BoxDecoration(color: (l['ok'] == true) ? const Color(0xFF10B981) : const Color(0xFFF59E0B), shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Expanded(child: Text('${l['time']}  ${l['text']}', style: const TextStyle(fontSize: 12, color: Color(0xFF334155)))),
              ]),
            )),
        ]),
      ),
    );
  }
}
