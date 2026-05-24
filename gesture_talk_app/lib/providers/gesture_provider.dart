import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class GestureProvider extends ChangeNotifier {
  CameraController? _cameraController;
  bool _isProcessing = false;
  bool _isStreaming = false;

  String _currentPrediction = '';
  String _currentSentence = '';
  String _displayWord = '';
  String _action = '';
  bool _handDetected = false;
  List<String> _rawWords = [];

  String _userId = 'default_user';

  // ─── Cooldown for displayed word (local) ────
  String _lastAddedWord = '';
  DateTime _lastAddedTime = DateTime.now();
  static const Duration wordCooldown = Duration(milliseconds: 1500);

  // Getters
  CameraController? get cameraController => _cameraController;
  bool get isProcessing => _isProcessing;
  bool get isStreaming => _isStreaming;
  bool get isCameraInitialized =>
      _cameraController?.value.isInitialized ?? false;
  String get currentPrediction => _currentPrediction;
  String get currentSentence => _currentSentence;
  String get displayWord => _displayWord;
  String get action => _action;
  bool get handDetected => _handDetected;
  List<String> get rawWords => _rawWords;
  String get userId => _userId;

  Future<void> initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty) {
        _cameraController = CameraController(
          cameras.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.front,
            orElse: () => cameras.first,
          ),
          ResolutionPreset.medium,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.jpeg,
        );
        await _cameraController!.initialize();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  void setUserId(String id) => _userId = id;

  Future<void> processFrame() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return; // braces added ✅
    }
    if (_isProcessing) {
      return; // braces added ✅
    }
    _isProcessing = true;

    try {
      final image = await _cameraController!.takePicture();
      final bytes = await image.readAsBytes();

      final result = await ApiService.predictGesture(
        imageBytes: bytes,
        userId: _userId,
      );

      if (result['success'] == true) {
        _handDetected = result['hand_detected'] ?? false;
        _currentPrediction =
            result['smoothed_prediction'] ?? result['prediction'] ?? '';
        _currentSentence = result['sentence'] ?? '';
        _action = result['action'] ?? '';
        _rawWords = List<String>.from(result['raw_words'] ?? []);

        final now = DateTime.now();
        final newWord = result['display_word'] ?? '';
        if (newWord.isNotEmpty &&
            newWord != _lastAddedWord &&
            now.difference(_lastAddedTime) > wordCooldown) {
          _displayWord = newWord;
          _lastAddedWord = newWord;
          _lastAddedTime = now;
        } else if (newWord.isEmpty) {
          _displayWord = newWord;
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error processing frame: $e');
    } finally {
      _isProcessing = false;
    }
  }

  void startStreaming() {
    if (_isStreaming) {
      return; // braces added ✅
    }
    _isStreaming = true;
    notifyListeners();
    _processLoop();
  }

  void _processLoop() async {
    while (_isStreaming && _cameraController != null) {
      await processFrame();
      // Wait 1.5 seconds between frames (adjustable)
      await Future.delayed(const Duration(milliseconds: 1500));
    }
  }

  void stopStreaming() {
    _isStreaming = false;
    notifyListeners();
  }

  Future<void> clearSentence() async {
    await ApiService.clearSentence(_userId);
    _currentSentence = '';
    _rawWords = [];
    _displayWord = '';
    notifyListeners();
  }

  Future<void> undoWord() async {
    final result = await ApiService.undoWord(_userId);
    if (result['success'] == true) {
      _currentSentence = result['current_sentence'] ?? '';
      notifyListeners();
    }
  }

  Future<void> addWordManually(String word) async {
    await ApiService.addWord(_userId, word);
    final sentenceResult = await ApiService.getSentence(_userId);
    if (sentenceResult['success'] == true) {
      _currentSentence = sentenceResult['sentence'] ?? '';
      _rawWords = List<String>.from(sentenceResult['words'] ?? []);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    stopStreaming();
    _cameraController?.dispose();
    super.dispose();
  }
}
