import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bheeshma/data/roleplay_scenarios.dart';
import 'package:bheeshma/screens/home_screen.dart';
import 'package:bheeshma/state/tutor_controller.dart';

void main() {
  test('All 7 Karnataka roleplay scenarios are defined', () {
    expect(kKarnatakaRoleplays.length, 7);
    expect(kKarnatakaRoleplays.map((e) => e.id), containsAll([
      'auto_rickshaw',
      'bmtc_bus',
      'house_help',
      'landlord',
      'darshini_hotel',
      'vegetable_market',
      'office_small_talk',
    ]));
  });

  testWidgets('HomeScreen renders language toggle, level selector, and 3 tabs', (tester) async {
    final controller = TutorController();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    expect(find.text('ಕನ್ನಡ'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
    expect(find.text('Beginner'), findsOneWidget);
    expect(find.text('Free Chat'), findsOneWidget);
    expect(find.text('Daily Lesson'), findsOneWidget);
    expect(find.text('Roleplays'), findsOneWidget);
    expect(find.text('Hold to Speak'), findsOneWidget);
  });
}
