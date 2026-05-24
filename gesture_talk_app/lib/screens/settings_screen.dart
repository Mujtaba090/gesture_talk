import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  double _speechRate = 0.45;
  bool _darkMode = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _speechRate = prefs.getDouble('speechRate') ?? 0.45;
      _darkMode = prefs.getBool('darkMode') ?? true;
    });
  }

  Future<void> _setSpeechRate(double rate) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('speechRate', rate);
    final tts = FlutterTts();
    await tts.setSpeechRate(rate);
    setState(() => _speechRate = rate);
  }

  Future<void> _toggleDarkMode(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkMode', val);
    setState(() => _darkMode = val);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        title: Text('Settings', style: GoogleFonts.poppins()),
        backgroundColor: Colors.teal.shade800,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title:
                const Text('Dark Mode', style: TextStyle(color: Colors.white)),
            value: _darkMode,
            onChanged: _toggleDarkMode,
            activeThumbColor: Colors.teal,
          ),
          ListTile(
            title: const Text('Speech Rate',
                style: TextStyle(color: Colors.white)),
            subtitle: Slider(
              value: _speechRate,
              min: 0.0,
              max: 1.0,
              divisions: 10,
              label: _speechRate.toStringAsFixed(1),
              onChanged: (val) => setState(() => _speechRate = val),
              onChangeEnd: _setSpeechRate,
              activeColor: Colors.teal,
            ),
          ),
          const Divider(color: Colors.white24),
          const ListTile(
            leading: Icon(Icons.info_outline, color: Colors.teal),
            title: Text('About Gesture Talk',
                style: TextStyle(color: Colors.white)),
            subtitle: Text('Version 2.0\nHCI-Driven University Project',
                style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }
}
