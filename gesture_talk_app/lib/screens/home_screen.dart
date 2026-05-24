import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:camera/camera.dart';
import '../providers/gesture_provider.dart';
import '../providers/auth_provider.dart';
import '../services/local_storage_service.dart'; // ✅ Local storage
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'result_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final FlutterTts _flutterTts = FlutterTts();
  final LocalStorageService _storageService =
      LocalStorageService(); // ✅ Changed
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  bool _isSpeaking = false;

  String get _userId =>
      context.read<AppAuthProvider>().user?.uid ?? 'anonymous';

  @override
  void initState() {
    super.initState();
    _initTts();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<GestureProvider>();
      provider.setUserId(_userId);
      provider.initializeCamera();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setSpeechRate(0.45);
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setVolume(1.0);
  }

  Future<void> _speak(String text) async {
    if (text.isEmpty) return;
    setState(() => _isSpeaking = true);
    await _flutterTts.speak(text);
    setState(() => _isSpeaking = false);
  }

  void _provideHapticFeedback() {
    HapticFeedback.lightImpact();
  }

  Future<void> _saveSentence() async {
    final provider = context.read<GestureProvider>();
    if (provider.currentSentence.isEmpty) return;
    try {
      await _storageService.saveSentence(
        userId: _userId,
        sentence: provider.currentSentence,
        words: provider.rawWords,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('✅ Sentence saved!'),
            backgroundColor: Colors.green.shade700,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showGestureCheatSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.grey.shade900,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade600,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 16),
            const Text('Gesture Cheat Sheet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _cheatChip('Hello', Icons.waving_hand),
                _cheatChip('Thank You', Icons.favorite),
                _cheatChip('Yes', Icons.check),
                _cheatChip('No', Icons.close),
                _cheatChip('I Love You', Icons.favorite_border),
                _cheatChip('Help', Icons.help),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _cheatChip(String label, IconData icon) {
    return Chip(
      avatar: Icon(icon, size: 18, color: Colors.teal),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      backgroundColor: Colors.teal.withValues(alpha: 0.15),
    );
  }

  void _goToResult() {
    final provider = context.read<GestureProvider>();
    if (provider.currentSentence.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            sentence: provider.currentSentence,
            words: provider.rawWords,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = context.watch<AppAuthProvider>().user?.email ?? 'User';
    final provider = context.watch<GestureProvider>();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.gesture, color: Colors.white),
            const SizedBox(width: 8),
            Text('Gesture Talk',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          ],
        ),
        backgroundColor: Colors.teal.shade800.withValues(alpha: 0.8),
        elevation: 0,
        actions: [
          Icon(Icons.cloud_done, color: Colors.green.shade300, size: 20),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.teal.shade300,
            child: Text(
              userEmail[0].toUpperCase(),
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) {
              if (value == 'history') {
                // Navigate to HistoryScreen
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HistoryScreen()),
                );
              } else if (value == 'cheatsheet') {
                _showGestureCheatSheet();
              }
              // Sign out removed
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                  value: 'cheatsheet',
                  child: ListTile(
                      leading: Icon(Icons.help),
                      title: Text('Gesture Cheat Sheet'))),
              const PopupMenuItem(
                  value: 'history',
                  child: ListTile(
                      leading: Icon(Icons.history), title: Text('History'))),
            ],
          ),
        ],
      ),
      floatingActionButton: provider.currentSentence.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _goToResult,
              backgroundColor: Colors.teal,
              icon: const Icon(Icons.done_all),
              label: const Text('Finish'),
            )
          : null,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF1A1A2E),
              Colors.teal.shade900.withValues(alpha: 0.8)
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) => Transform.scale(
                      scale:
                          provider.handDetected ? _pulseAnimation.value : 1.0,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: provider.handDetected
                                ? Colors.green
                                : Colors.grey.shade700,
                            width: provider.handDetected ? 3 : 2,
                          ),
                          boxShadow: provider.handDetected
                              ? [
                                  BoxShadow(
                                      color:
                                          Colors.green.withValues(alpha: 0.4),
                                      blurRadius: 20,
                                      spreadRadius: 5)
                                ]
                              : [],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: provider.isCameraInitialized
                              ? CameraPreview(provider.cameraController!)
                              : _buildCameraPlaceholder(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Persistent word display
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: GlassCard(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.teal.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          provider.displayWord.isEmpty
                              ? 'Waiting for gesture...'
                              : provider.displayWord,
                          style: TextStyle(
                            color: Colors.teal.shade300,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (provider.currentSentence.isEmpty)
                        Shimmer.fromColors(
                          baseColor: Colors.grey.shade700,
                          highlightColor: Colors.grey.shade400,
                          child: const Text('Waiting for gestures...',
                              style: TextStyle(fontSize: 18)),
                        )
                      else
                        Text(
                          provider.currentSentence,
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                              color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                      const SizedBox(height: 8),
                      Text(
                        '${provider.rawWords.length} words',
                        style: TextStyle(
                            color: Colors.grey.shade500, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              // Control Buttons
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ActionButton(
                      icon: provider.isStreaming
                          ? Icons.stop_circle
                          : Icons.play_circle,
                      label: provider.isStreaming ? 'STOP' : 'START',
                      onTap: () {
                        _provideHapticFeedback();
                        if (provider.isStreaming) {
                          provider.stopStreaming();
                        } else {
                          provider.startStreaming();
                        }
                      },
                    ),
                    _ActionButton(
                      icon: _isSpeaking ? Icons.volume_up : Icons.volume_down,
                      label: 'SPEAK',
                      onTap: () {
                        _provideHapticFeedback();
                        _speak(provider.currentSentence);
                      },
                    ),
                    _ActionButton(
                      icon: Icons.save_alt,
                      label: 'SAVE',
                      onTap: () {
                        _provideHapticFeedback();
                        _saveSentence();
                      },
                    ),
                    _ActionButton(
                      icon: Icons.undo,
                      label: 'UNDO',
                      onTap: () {
                        _provideHapticFeedback();
                        provider.undoWord();
                      },
                    ),
                    _ActionButton(
                      icon: Icons.clear_all,
                      label: 'CLEAR',
                      onTap: () {
                        _provideHapticFeedback();
                        provider.clearSentence();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraPlaceholder() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam_off, size: 48, color: Colors.grey.shade600),
            const SizedBox(height: 16),
            Text(
              'Camera not available on web',
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  const GlassCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 15)
        ],
      ),
      child: child,
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.teal.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.teal.shade300, width: 1.5),
            ),
            child: Icon(icon, color: Colors.teal.shade300, size: 26),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                  color: Colors.teal.shade200,
                  fontSize: 10,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
