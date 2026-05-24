import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class ApiService {
  // ============================================================
  // CHANGE THIS TO YOUR COMPUTER'S IP ADDRESS
  // ============================================================
  static const String baseUrl = 'http://192.168.100.157:8095';

  /// Predict gesture from camera frame
  static Future<Map<String, dynamic>> predictGesture({
    required Uint8List imageBytes,
    required String userId,
  }) async {
    try {
      final base64Image = base64Encode(imageBytes);

      final response = await http
          .post(
            Uri.parse('$baseUrl/api/predict'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'image': base64Image,
              'user_id': userId,
            }),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {
        'success': false,
        'error': 'Server error: ${response.statusCode}'
      };
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Get current sentence
  static Future<Map<String, dynamic>> getSentence(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/sentence/$userId'),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Clear entire sentence
  static Future<bool> clearSentence(String userId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/clear/$userId'),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  /// Undo last word
  static Future<Map<String, dynamic>> undoWord(String userId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/undo/$userId'),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Get text for speech
  static Future<Map<String, dynamic>> getSpeakText(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/speak/$userId'),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Manually add word
  static Future<bool> addWord(String userId, String word) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/add_word/$userId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'word': word}),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
