import 'package:flutter/material.dart';

class ResultScreen extends StatelessWidget {
  final String sentence;
  final List<String> words;

  const ResultScreen({super.key, required this.sentence, required this.words});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(sentence,
              style: const TextStyle(fontSize: 24, color: Colors.white)),
        ),
      ),
    );
  }
}
