import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Save sentence to Firestore
  Future<void> saveSentence({
    required String userId,
    required String sentence,
    required List<String> words,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('sentences')
          .add({
        'sentence': sentence,
        'words': words,
        'word_count': words.length,
        'timestamp': FieldValue.serverTimestamp(),
        'type': 'gesture_generated',
      });

      // Update user document
      await _firestore.collection('users').doc(userId).set({
        'total_sentences': FieldValue.increment(1),
        'last_active': FieldValue.serverTimestamp(),
        'app_version': '1.0.0',
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving to Firebase: $e');
      rethrow;
    }
  }

  /// Get sentence history
  Future<List<Map<String, dynamic>>> getHistory({
    required String userId,
    int limit = 50,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('sentences')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        // FIXED: Handle null timestamp properly
        String timestampString = '';
        if (data.containsKey('timestamp') && data['timestamp'] != null) {
          final timestamp = data['timestamp'] as Timestamp;
          timestampString = timestamp.toDate().toIso8601String();
        }

        return {
          'id': doc.id,
          'sentence': data['sentence'] ?? '',
          'words': data['words'] ?? [],
          'word_count': data['word_count'] ?? 0,
          'timestamp': timestampString,
          'type': data['type'] ?? 'gesture_generated',
        };
      }).toList();
    } catch (e) {
      debugPrint('Error fetching history: $e');
      return [];
    }
  }

  /// Delete a sentence
  Future<void> deleteSentence({
    required String userId,
    required String sentenceId,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('sentences')
          .doc(sentenceId)
          .delete();
    } catch (e) {
      debugPrint('Error deleting: $e');
      rethrow;
    }
  }
}
