import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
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

  static const _primaryNavy = Color(0xFF1E3A5F);
  static const _secondarySaffron = Color(0xFFE6A82E);
  static const _lightSurface = Color(0xFFFAF9F6);
  static const _darkSurface = Color(0xFF121417);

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
      seedColor: _primaryNavy,
      secondary: _secondarySaffron,
      surface: _lightSurface,
      brightness: Brightness.light,
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: _primaryNavy,
      secondary: _secondarySaffron,
      surface: _darkSurface,
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'BhasaVyas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: lightScheme,
        scaffoldBackgroundColor: _lightSurface,
        textTheme: _buildIndicTextTheme(ThemeData.light().textTheme),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: darkScheme,
        scaffoldBackgroundColor: _darkSurface,
        textTheme: _buildIndicTextTheme(ThemeData.dark().textTheme),
      ),
      themeMode: ThemeMode.system,
      home: Consumer<TutorController>(
        builder: (context, controller, _) {
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: controller.hasCompletedOnboarding
                ? const HomeScreen()
                : const OnboardingScreen(),
          );
        },
      ),
    );
  }
}
