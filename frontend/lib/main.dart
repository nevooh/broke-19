import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const BrokeAt19App());
}

class BrokeAt19App extends StatelessWidget {
  const BrokeAt19App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BrokeAt19',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.black,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}