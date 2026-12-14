import 'package:material_ui/material_ui.dart';

import '../../theme/shirube_theme.dart';
import 'word_visual_spec.dart';

WordVisualSpec? peoplePlacesVisualSpec(String slug, ShirubePalette palette) {
  final red = palette.hankoSeal;
  final indigo = palette.accentIndigo;
  final green = palette.strokeOverlayMatch;
  final gold = palette.streakGold;

  return switch (slug) {
    // Colors (true visual swatches!)
    'aka' => WordVisualSpec(
        color: const Color(0xFFEF4444), swatch: const Color(0xFFEF4444)),
    'ao' => WordVisualSpec(
        color: const Color(0xFF3B82F6), swatch: const Color(0xFF3B82F6)),
    'shiro' => WordVisualSpec(
        color: const Color(0xFFF5F5F4), swatch: const Color(0xFFFAFAFA)),
    'kuro' => WordVisualSpec(
        color: palette.inkSecondary, swatch: const Color(0xFF171717)),
    'kiiro' => WordVisualSpec(
        color: const Color(0xFFFACC15), swatch: const Color(0xFFFACC15)),
    'iro' => WordVisualSpec(icon: Icons.palette_rounded, color: gold),

    // Numbers (clean numeral seals!)
    'ichi' => WordVisualSpec(label: '1', color: indigo),
    'san' => WordVisualSpec(label: '3', color: indigo),
    'yon' => WordVisualSpec(label: '4', color: indigo),
    'roku' => WordVisualSpec(label: '6', color: indigo),
    'nana' => WordVisualSpec(label: '7', color: indigo),
    'hachi' => WordVisualSpec(label: '8', color: indigo),
    'kyuu' => WordVisualSpec(label: '9', color: indigo),
    'juu' => WordVisualSpec(label: '10', color: indigo),

    // Greetings & core responses
    'hai' => WordVisualSpec(icon: Icons.check_circle_rounded, color: green),
    'iie' => WordVisualSpec(icon: Icons.cancel_rounded, color: red),
    'arigatou' =>
      WordVisualSpec(icon: Icons.volunteer_activism_rounded, color: gold),
    'sumimasen' =>
      WordVisualSpec(icon: Icons.front_hand_rounded, color: indigo),
    'sayounara' =>
      WordVisualSpec(icon: Icons.waving_hand_rounded, color: indigo),
    'ohayou' => WordVisualSpec(icon: Icons.wb_twilight_rounded, color: gold),
    'konnichiwa' => WordVisualSpec(icon: Icons.wb_sunny_rounded, color: gold),
    'konbanwa' =>
      WordVisualSpec(icon: Icons.nights_stay_rounded, color: indigo),
    'oyasumi' => WordVisualSpec(icon: Icons.bedtime_rounded, color: indigo),

    // People & feelings
    'ai' => WordVisualSpec(icon: Icons.favorite_rounded, color: red),
    'watashi' => WordVisualSpec(icon: Icons.person_rounded, color: indigo),
    'anata' =>
      WordVisualSpec(icon: Icons.record_voice_over_rounded, color: indigo),
    'namae' => WordVisualSpec(icon: Icons.badge_rounded, color: gold),
    'tomodachi' => WordVisualSpec(icon: Icons.group_rounded, color: green),
    'kazoku' =>
      WordVisualSpec(icon: Icons.family_restroom_rounded, color: gold),
    'chichi' ||
    'otoko' =>
      WordVisualSpec(icon: Icons.man_rounded, color: indigo),
    'haha' || 'onna' => WordVisualSpec(icon: Icons.woman_rounded, color: red),
    'ani' || 'otouto' => WordVisualSpec(icon: Icons.boy_rounded, color: indigo),
    'ane' || 'imouto' => WordVisualSpec(icon: Icons.girl_rounded, color: red),
    'kodomo' => WordVisualSpec(icon: Icons.child_care_rounded, color: gold),
    'isha' => WordVisualSpec(icon: Icons.medical_services_rounded, color: red),

    // Places & directions
    'ie' || 'uchi' => WordVisualSpec(icon: Icons.home_rounded, color: gold),
    'ue' => WordVisualSpec(icon: Icons.arrow_upward_rounded, color: indigo),
    'eki' => WordVisualSpec(icon: Icons.subway_rounded, color: indigo),
    'nihon' => WordVisualSpec(icon: Icons.flag_rounded, color: red),
    'heya' => WordVisualSpec(icon: Icons.meeting_room_rounded, color: gold),
    'mado' => WordVisualSpec(icon: Icons.window_rounded, color: indigo),
    'mise' => WordVisualSpec(icon: Icons.storefront_rounded, color: green),
    'machi' => WordVisualSpec(icon: Icons.location_city_rounded, color: indigo),
    'kuni' => WordVisualSpec(icon: Icons.public_rounded, color: green),
    'michi' => WordVisualSpec(icon: Icons.alt_route_rounded, color: gold),
    'hoteru' => WordVisualSpec(icon: Icons.hotel_rounded, color: indigo),
    'toire' => WordVisualSpec(icon: Icons.wc_rounded, color: indigo),
    'doa' => WordVisualSpec(icon: Icons.door_front_door_rounded, color: gold),
    _ => null,
  };
}
