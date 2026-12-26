import 'package:chess_clock/screens/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:chess_clock/screens/clock_page.dart';

void main () => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    onGenerateRoute: (settings) {
      if (settings.name == '/') {
        return MaterialPageRoute(builder: (_) => const ClockPage());
      }
      if (settings.name == '/settings') {
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute<Map<String, dynamic>>(
          builder: (_) => SettingsPage(initialData: args),
        );
      }
      return null;
    },
  );
}
