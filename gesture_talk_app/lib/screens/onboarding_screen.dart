import 'package:flutter/material.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback? onFinish;
  const OnboardingScreen({super.key, this.onFinish});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, String>> _pages = [
    {
      'title': 'Show Your Hands',
      'desc': 'Use simple hand gestures to communicate.',
      'emoji': '👋',
    },
    {
      'title': 'Convert to Text',
      'desc': 'Your gestures are instantly converted into sentences.',
      'emoji': '📝',
    },
    {
      'title': 'Speak & Save',
      'desc': 'Listen to the sentence or save it for later.',
      'emoji': '🔊',
    },
  ];

  void _finish() {
    widget.onFinish?.call();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _currentPage = i),
              itemBuilder: (_, i) {
                final page = _pages[i];
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 60),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(page['emoji']!,
                          style: const TextStyle(fontSize: 80)),
                      const SizedBox(height: 40),
                      Text(page['title']!,
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                      const SizedBox(height: 16),
                      Text(page['desc']!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 16, color: Colors.white70)),
                    ],
                  ),
                );
              },
            ),
          ),
          // Bottom controls
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 30),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _finish,
                  child:
                      const Text('Skip', style: TextStyle(color: Colors.grey)),
                ),
                // Page indicators
                Row(
                  children: List.generate(_pages.length, (i) {
                    return Container(
                      width: _currentPage == i ? 24 : 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: _currentPage == i ? Colors.teal : Colors.grey,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                  onPressed: () {
                    if (_currentPage == _pages.length - 1) {
                      _finish();
                    } else {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeIn,
                      );
                    }
                  },
                  child: Text(
                      _currentPage == _pages.length - 1 ? 'Start' : 'Next'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
