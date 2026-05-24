import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/local_storage_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final LocalStorageService _storageService = LocalStorageService();
  List<Map<String, dynamic>> _sentences = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = context.read<AppAuthProvider>().user;
    if (user != null) {
      final data = await _storageService.getHistory(userId: user.uid);
      _sentences = data;
    }
    setState(() => _loading = false);
  }

  Future<void> _delete(String id) async {
    final user = context.read<AppAuthProvider>().user;
    if (user == null) return;
    await _storageService.deleteSentence(userId: user.uid, sentenceId: id);
    setState(() => _sentences.removeWhere((s) => s['id'] == id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('History', style: GoogleFonts.poppins()),
        backgroundColor: Colors.teal.shade800,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.teal))
          : _sentences.isEmpty
              ? const Center(
                  child: Text('No saved sentences yet',
                      style: TextStyle(color: Colors.white70, fontSize: 18)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _sentences.length,
                  itemBuilder: (_, i) {
                    final s = _sentences[i];
                    return Card(
                      color: Colors.white.withValues(alpha: 0.08),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        title: Text(s['sentence'] ?? '',
                            style: const TextStyle(color: Colors.white)),
                        subtitle: Text(s['timestamp'] ?? '',
                            style: const TextStyle(color: Colors.white54)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _delete(s['id'] ?? ''),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
