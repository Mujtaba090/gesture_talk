import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static const _keyPrefix = 'sentences_';

  /// Save a sentence locally
  Future<void> saveSentence({
    required String userId,
    required String sentence,
    required List<String> words,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_keyPrefix$userId';
    final existingData = prefs.getStringList(key) ?? [];

    final entry = jsonEncode({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'sentence': sentence,
      'words': words,
      'timestamp': DateTime.now().toIso8601String(),
    });

    existingData.add(entry);
    await prefs.setStringList(key, existingData);
  }

  /// Get sentence history
  Future<List<Map<String, dynamic>>> getHistory({
    required String userId,
    int limit = 50,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_keyPrefix$userId';
    final rawList = prefs.getStringList(key) ?? [];

    final List<Map<String, dynamic>> history =
        rawList.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();

    // Sort by timestamp descending (newest first)
    history.sort((a, b) =>
        (b['timestamp'] as String).compareTo(a['timestamp'] as String));

    // Apply limit
    return history.take(limit).toList();
  }

  /// Delete a single sentence
  Future<void> deleteSentence({
    required String userId,
    required String sentenceId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_keyPrefix$userId';
    final rawList = prefs.getStringList(key) ?? [];

    rawList.removeWhere((entry) {
      final map = jsonDecode(entry) as Map<String, dynamic>;
      return map['id'] == sentenceId;
    });

    await prefs.setStringList(key, rawList);
  }
}
