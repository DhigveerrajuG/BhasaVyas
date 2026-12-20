import 'package:material_ui/material_ui.dart';
import '../models/tutor_types.dart';

/// Returns the 7 everyday roleplay scenarios adapted to the selected [language]'s region.
List<RoleplayScenario> getRoleplaysForLanguage(TutorLanguage language) {
  final (
    city,
    busTitle,
    busCharacter,
    busContext,
    foodTitle,
    foodSubtitle,
    foodCharacter,
    foodContext,
  ) = switch (language) {
    TutorLanguage.kannada => (
        'Bengaluru',
        'BMTC bus travel',
        'BMTC bus conductor',
        'Inside a busy BMTC bus heading toward Majestic, issuing tickets and calling out stops.',
        'Ordering at a Darshini',
        'Ordering masala dosa, filter coffee, and spice adjustments',
        'Darshini counter server',
        'A bustling Bengaluru morning Darshini serving crispy masala dosa, idli-vada, and filter coffee.',
      ),
    TutorLanguage.hindi => (
        'Delhi / Mumbai',
        'Metro & city bus travel',
        'Metro / bus ticket attendant',
        'At a busy city transit counter asking for the right line, platform, and ticket.',
        'Ordering at a local Dhaba / Café',
        'Ordering parathas, masala chai, and spice adjustments',
        'Friendly dhaba server',
        'A lively neighbourhood dhaba serving hot parathas, dal, and cutting chai.',
      ),
    TutorLanguage.tamil => (
        'Chennai',
        'MTC bus travel',
        'MTC bus conductor',
        'Inside a Chennai MTC bus heading toward T. Nagar, asking for stops and buying a ticket.',
        'Ordering at a local Mess / Hotel',
        'Ordering pongal, dosai, filter coffee, and spice adjustments',
        'Local tiffin server',
        'A popular Chennai morning tiffin hotel serving hot dosai, pongal, and filter kaapi.',
      ),
    TutorLanguage.malayalam => (
        'Kochi',
        'KSRTC / city bus travel',
        'KSRTC bus conductor',
        'Inside a Kochi city bus, asking for the right stop and buying a ticket.',
        'Ordering at a Thattukada / Café',
        'Ordering appam, stew, chaya, and spice adjustments',
        'Thattukada cook / server',
        'A warm Kerala eatery serving hot appam, puttu, and fresh chaya.',
      ),
    TutorLanguage.telugu => (
        'Hyderabad',
        'TSRTC / Metro travel',
        'TSRTC bus conductor',
        'Inside a Hyderabad city bus heading toward Secunderabad, asking for stops and buying a ticket.',
        'Ordering at a Tiffin Centre',
        'Ordering pesarattu, idli, filter coffee, and spice adjustments',
        'Tiffin centre server',
        'A busy Hyderabad morning tiffin centre serving pesarattu, upma, and chai.',
      ),
  };

  return [
    RoleplayScenario(
      id: 'auto_rickshaw',
      title: 'Auto-rickshaw ride',
      subtitle: 'Negotiating meter/fare and giving drop directions',
      category: 'Commute',
      accentColor: const Color(0xFFE06D3B),
      icon: Icons.electric_rickshaw_rounded,
      aiCharacter: '$city auto-rickshaw driver',
      locationContext:
          'Outside a busy $city metro station, negotiating meter or fare and drop directions.',
    ),
    RoleplayScenario(
      id: 'city_bus',
      title: busTitle,
      subtitle: 'Asking the conductor for the right bus stop & buying a ticket',
      category: 'Commute',
      accentColor: const Color(0xFF2563EB),
      icon: Icons.directions_bus_rounded,
      aiCharacter: busCharacter,
      locationContext: busContext,
    ),
    RoleplayScenario(
      id: 'house_help',
      title: 'Talking to a house help / cook',
      subtitle: 'Explaining cleaning tasks, groceries, or food preferences politely',
      category: 'Home',
      accentColor: const Color(0xFF0D9488),
      icon: Icons.cleaning_services_rounded,
      aiCharacter: 'Friendly house help / home cook',
      locationContext:
          'At home in $city in the morning, discussing daily cleaning, spice levels, and groceries.',
    ),
    RoleplayScenario(
      id: 'landlord',
      title: 'Talking to a landlord / house owner',
      subtitle: 'Discussing rent, maintenance, or water/electricity timing',
      category: 'Home',
      accentColor: const Color(0xFF7C3AED),
      icon: Icons.home_work_rounded,
      aiCharacter: '$city house owner / landlord',
      locationContext:
          'In a residential apartment in $city, discussing rent payment, tap repair, and water supply timings.',
    ),
    RoleplayScenario(
      id: 'local_food',
      title: foodTitle,
      subtitle: foodSubtitle,
      category: 'Food',
      accentColor: const Color(0xFFD97706),
      icon: Icons.restaurant_rounded,
      aiCharacter: foodCharacter,
      locationContext: foodContext,
    ),
    RoleplayScenario(
      id: 'vegetable_market',
      title: 'Bargaining at a local market',
      subtitle: 'Asking prices per kg and requesting fresh items',
      category: 'Market',
      accentColor: const Color(0xFF16A34A),
      icon: Icons.shopping_basket_rounded,
      aiCharacter: 'Local vegetable & fruit vendor',
      locationContext:
          'A vibrant $city neighbourhood market stall selling tomatoes, onions, coriander, and bananas by the kg.',
    ),
    RoleplayScenario(
      id: 'office_small_talk',
      title: 'Office small talk',
      subtitle: 'Greeting colleagues and chatting casually during a tea break',
      category: 'Work',
      accentColor: const Color(0xFF4F46E5),
      icon: Icons.coffee_rounded,
      aiCharacter: 'Friendly office colleague',
      locationContext:
          'Office pantry / chai break in $city, chatting about work, weekend plans, and weather.',
    ),
  ];
}
