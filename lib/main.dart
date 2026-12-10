import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
      child: const BhasaVyasApp(),
    ),
  );
}

class BhasaVyasApp extends StatelessWidget {
  const BhasaVyasApp({super.key});

  static const _primarySeed = Color(0xFF3B38A0);
  static const _secondaryAccent = Color(0xFFE06D3B);

  TextTheme _buildIndicTextTheme(TextTheme base) {
    final fallbacks = <String>[
      if (GoogleFonts.notoSansKannada().fontFamily != null)
        GoogleFonts.notoSansKannada().fontFamily!,
      if (GoogleFonts.notoSansDevanagari().fontFamily != null)
        GoogleFonts.notoSansDevanagari().fontFamily!,
      if (GoogleFonts.notoSansTamil().fontFamily != null)
        GoogleFonts.notoSansTamil().fontFamily!,
      if (GoogleFonts.notoSansMalayalam().fontFamily != null)
        GoogleFonts.notoSansMalayalam().fontFamily!,
      if (GoogleFonts.notoSansTelugu().fontFamily != null)
        GoogleFonts.notoSansTelugu().fontFamily!,
    ];

    return GoogleFonts.plusJakartaSansTextTheme(base).apply(
      fontFamilyFallback: fallbacks,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: _primarySeed,
      secondary: _secondaryAccent,
      brightness: Brightness.light,
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: _primarySeed,
      secondary: _secondaryAccent,
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'BhasaVyas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: lightScheme,
        textTheme: _buildIndicTextTheme(ThemeData.light().textTheme),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: darkScheme,
        textTheme: _buildIndicTextTheme(ThemeData.dark().textTheme),
      ),
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
