import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/home_screen.dart';
import 'state/tutor_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = TutorController();
  await controller.init();

  runApp(
    ChangeNotifierProvider.value(
      value: controller,
      child: const BheeshmaApp(),
    ),
  );
}

class BheeshmaApp extends StatelessWidget {
  const BheeshmaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bheeshma Tutor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6366F1),
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
