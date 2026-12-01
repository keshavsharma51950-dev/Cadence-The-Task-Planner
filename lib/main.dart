import 'package:flutter/material.dart';

import 'screens/planner_home_screen.dart';
import 'state/planner_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CadenceApp());
}

class CadenceApp extends StatefulWidget {
  const CadenceApp({super.key});

  @override
  State<CadenceApp> createState() => _CadenceAppState();
}

class _CadenceAppState extends State<CadenceApp> {
  late final PlannerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PlannerController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF2563EB);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Cadence Task Planner',
          debugShowCheckedModeBanner: false,
          themeMode: _controller.isDark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              brightness: Brightness.light,
            ),
            scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seed,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF020617),
          ),
          home: PlannerHomeScreen(controller: _controller),
        );
      },
    );
  }
}
