import 'package:flutter/material.dart';
import '../models/tutor_types.dart';

const List<RoleplayScenario> kKarnatakaRoleplays = [
  RoleplayScenario(
    id: 'auto_rickshaw',
    title: 'Auto-rickshaw ride',
    subtitle: 'Negotiating meter/fare and giving drop directions',
    icon: Icons.electric_rickshaw_rounded,
    aiCharacter: 'Bengaluru auto-rickshaw driver',
    locationContext: 'Outside Indiranagar Metro Station, negotiating meter or fare and drop directions.',
  ),
  RoleplayScenario(
    id: 'bmtc_bus',
    title: 'BMTC bus travel',
    subtitle: 'Asking the conductor for the right bus stop & buying a ticket',
    icon: Icons.directions_bus_rounded,
    aiCharacter: 'BMTC bus conductor',
    locationContext: 'Inside a busy BMTC bus heading toward Majestic / Silk Board, issuing tickets and calling out stops.',
  ),
  RoleplayScenario(
    id: 'house_help',
    title: 'Talking to a house help / cook',
    subtitle: 'Explaining cleaning tasks, groceries, or food preferences politely',
    icon: Icons.cleaning_services_rounded,
    aiCharacter: 'Friendly house help / home cook',
    locationContext: 'At home in the morning, discussing daily cleaning, spice levels, and vegetables needed.',
  ),
  RoleplayScenario(
    id: 'landlord',
    title: 'Talking to a landlord / house owner',
    subtitle: 'Discussing rent, maintenance, or water/electricity timing',
    icon: Icons.home_work_rounded,
    aiCharacter: 'Local house owner / landlord',
    locationContext: 'In a residential apartment in Karnataka, discussing rent payment, tap repair, and water supply timings.',
  ),
  RoleplayScenario(
    id: 'darshini_hotel',
    title: 'Ordering at a Darshini / local hotel',
    subtitle: 'Ordering masala dosa, filter coffee, and spice adjustments',
    icon: Icons.restaurant_rounded,
    aiCharacter: 'Darshini counter server',
    locationContext: 'A bustling morning Darshini tiffin centre serving crispy masala dosa, idli-vada, and filter coffee.',
  ),
  RoleplayScenario(
    id: 'vegetable_market',
    title: 'Bargaining at a local market',
    subtitle: 'Asking prices per kg and requesting fresh items',
    icon: Icons.shopping_basket_rounded,
    aiCharacter: 'Local vegetable & fruit vendor',
    locationContext: 'A vibrant neighbourhood market stall selling tomatoes, onions, coriander, and bananas by the kg.',
  ),
  RoleplayScenario(
    id: 'office_small_talk',
    title: 'Office small talk',
    subtitle: 'Greeting colleagues and chatting casually during a tea break',
    icon: Icons.coffee_rounded,
    aiCharacter: 'Friendly office colleague',
    locationContext: 'Office pantry / chai break in Bengaluru, chatting about work, weekend plans, and weather.',
  ),
];
