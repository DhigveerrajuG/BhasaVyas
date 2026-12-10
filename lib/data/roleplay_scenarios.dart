import 'package:flutter/material.dart';
import '../models/tutor_types.dart';

const List<RoleplayScenario> kKarnatakaRoleplays = [
  RoleplayScenario(
    id: 'auto_rickshaw',
    title: 'Auto-rickshaw ride',
    subtitle: 'Negotiating meter/fare and giving drop directions',
    category: 'Commute',
    accentColor: Color(0xFFE06D3B),
    icon: Icons.electric_rickshaw_rounded,
    aiCharacter: 'Local auto-rickshaw driver',
    locationContext:
        'Outside a busy metro station, negotiating meter or fare and drop directions.',
  ),
  RoleplayScenario(
    id: 'bmtc_bus',
    title: 'BMTC / City bus travel',
    subtitle: 'Asking the conductor for the right bus stop & buying a ticket',
    category: 'Commute',
    accentColor: Color(0xFF2563EB),
    icon: Icons.directions_bus_rounded,
    aiCharacter: 'City bus conductor',
    locationContext:
        'Inside a busy city bus, issuing tickets and calling out stops.',
  ),
  RoleplayScenario(
    id: 'house_help',
    title: 'Talking to a house help / cook',
    subtitle: 'Explaining cleaning tasks, groceries, or food preferences politely',
    category: 'Home',
    accentColor: Color(0xFF0D9488),
    icon: Icons.cleaning_services_rounded,
    aiCharacter: 'Friendly house help / home cook',
    locationContext:
        'At home in the morning, discussing daily cleaning, spice levels, and vegetables needed.',
  ),
  RoleplayScenario(
    id: 'landlord',
    title: 'Talking to a landlord / house owner',
    subtitle: 'Discussing rent, maintenance, or water/electricity timing',
    category: 'Home',
    accentColor: Color(0xFF7C3AED),
    icon: Icons.home_work_rounded,
    aiCharacter: 'Local house owner / landlord',
    locationContext:
        'In a residential apartment, discussing rent payment, tap repair, and water supply timings.',
  ),
  RoleplayScenario(
    id: 'darshini_hotel',
    title: 'Ordering at a Darshini / local hotel',
    subtitle: 'Ordering masala dosa, filter coffee, and spice adjustments',
    category: 'Food',
    accentColor: Color(0xFFD97706),
    icon: Icons.restaurant_rounded,
    aiCharacter: 'Local tiffin counter server',
    locationContext:
        'A bustling morning tiffin centre serving crispy masala dosa, idli-vada, and filter coffee.',
  ),
  RoleplayScenario(
    id: 'vegetable_market',
    title: 'Bargaining at a local market',
    subtitle: 'Asking prices per kg and requesting fresh items',
    category: 'Market',
    accentColor: Color(0xFF16A34A),
    icon: Icons.shopping_basket_rounded,
    aiCharacter: 'Local vegetable & fruit vendor',
    locationContext:
        'A vibrant neighbourhood market stall selling tomatoes, onions, coriander, and bananas by the kg.',
  ),
  RoleplayScenario(
    id: 'office_small_talk',
    title: 'Office small talk',
    subtitle: 'Greeting colleagues and chatting casually during a tea break',
    category: 'Work',
    accentColor: Color(0xFF4F46E5),
    icon: Icons.coffee_rounded,
    aiCharacter: 'Friendly office colleague',
    locationContext:
        'Office pantry / chai break, chatting about work, weekend plans, and weather.',
  ),
];
