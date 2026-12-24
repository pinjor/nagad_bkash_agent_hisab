import 'package:flutter/material.dart';

void main() {
  runApp(const HisabApp());
}

/// Root widget. Plan 2 Task 8 replaces the body with the router and shell.
class HisabApp extends StatelessWidget {
  const HisabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'HISAB360',
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: Center(child: Text('HISAB360'))),
    );
  }
}
