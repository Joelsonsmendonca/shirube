import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../theme/shirube_theme.dart';

/// Calm visual cue emblem for a Japanese word (color swatch for colors,
/// numeral seal for numbers, or semantic vector icon + accent tint for every
/// word in the catalog) so vocabulary forms a concrete visual anchor.
class WordVisualBadge extends StatelessWidget {
  const WordVisualBadge({
    super.key,
    required this.word,
    this.size = 56,
  });

  final WordEntry word;
  final double size;

  static String _slug(String id) {
    final parts = id.split(':');
    return parts.isEmpty ? id : parts.last;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final slug = _slug(word.id);
    final spec = _specFor(slug, palette);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: spec.color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: spec.color.withValues(alpha: 0.45),
          width: 1.4,
        ),
      ),
      child: spec.swatch != null
          ? Container(
              width: size * 0.56,
              height: size * 0.56,
              decoration: BoxDecoration(
                color: spec.swatch,
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.inkPrimary.withValues(alpha: 0.35),
                  width: 1.5,
                ),
              ),
            )
          : spec.label != null
              ? Text(
                  spec.label!,
                  style: TextStyle(
                    fontSize: size * 0.44,
                    fontWeight: FontWeight.w700,
                    color: spec.color,
                  ),
                )
              : Icon(
                  spec.icon,
                  size: size * 0.52,
                  color: spec.color,
                ),
    );
  }

  static _WordVisualSpec _specFor(String slug, ShirubePalette palette) {
    final red = palette.hankoSeal;
    final indigo = palette.accentIndigo;
    final green = palette.strokeOverlayMatch;
    final gold = palette.streakGold;

    return switch (slug) {
      // Colors (true visual swatches!)
      'aka' => _WordVisualSpec(
          color: const Color(0xFFEF4444), swatch: const Color(0xFFEF4444)),
      'ao' => _WordVisualSpec(
          color: const Color(0xFF3B82F6), swatch: const Color(0xFF3B82F6)),
      'shiro' => _WordVisualSpec(
          color: const Color(0xFFF5F5F4), swatch: const Color(0xFFFAFAFA)),
      'kuro' => _WordVisualSpec(
          color: palette.inkSecondary, swatch: const Color(0xFF171717)),
      'kiiro' => _WordVisualSpec(
          color: const Color(0xFFFACC15), swatch: const Color(0xFFFACC15)),
      'iro' => _WordVisualSpec(icon: Icons.palette_rounded, color: gold),

      // Numbers (clean numeral seals!)
      'ichi' => _WordVisualSpec(label: '1', color: indigo),
      'san' => _WordVisualSpec(label: '3', color: indigo),
      'yon' => _WordVisualSpec(label: '4', color: indigo),
      'roku' => _WordVisualSpec(label: '6', color: indigo),
      'nana' => _WordVisualSpec(label: '7', color: indigo),
      'hachi' => _WordVisualSpec(label: '8', color: indigo),
      'kyuu' => _WordVisualSpec(label: '9', color: indigo),
      'juu' => _WordVisualSpec(label: '10', color: indigo),

      // Greetings & core responses
      'hai' => _WordVisualSpec(icon: Icons.check_circle_rounded, color: green),
      'iie' => _WordVisualSpec(icon: Icons.cancel_rounded, color: red),
      'arigatou' =>
        _WordVisualSpec(icon: Icons.volunteer_activism_rounded, color: gold),
      'sumimasen' =>
        _WordVisualSpec(icon: Icons.front_hand_rounded, color: indigo),
      'sayounara' =>
        _WordVisualSpec(icon: Icons.waving_hand_rounded, color: indigo),
      'ohayou' => _WordVisualSpec(icon: Icons.wb_twilight_rounded, color: gold),
      'konnichiwa' =>
        _WordVisualSpec(icon: Icons.wb_sunny_rounded, color: gold),
      'konbanwa' =>
        _WordVisualSpec(icon: Icons.nights_stay_rounded, color: indigo),
      'oyasumi' => _WordVisualSpec(icon: Icons.bedtime_rounded, color: indigo),

      // People & feelings
      'ai' => _WordVisualSpec(icon: Icons.favorite_rounded, color: red),
      'watashi' => _WordVisualSpec(icon: Icons.person_rounded, color: indigo),
      'anata' =>
        _WordVisualSpec(icon: Icons.record_voice_over_rounded, color: indigo),
      'namae' => _WordVisualSpec(icon: Icons.badge_rounded, color: gold),
      'tomodachi' => _WordVisualSpec(icon: Icons.group_rounded, color: green),
      'kazoku' =>
        _WordVisualSpec(icon: Icons.family_restroom_rounded, color: gold),
      'chichi' ||
      'otoko' =>
        _WordVisualSpec(icon: Icons.man_rounded, color: indigo),
      'haha' ||
      'onna' =>
        _WordVisualSpec(icon: Icons.woman_rounded, color: red),
      'ani' ||
      'otouto' =>
        _WordVisualSpec(icon: Icons.boy_rounded, color: indigo),
      'ane' ||
      'imouto' =>
        _WordVisualSpec(icon: Icons.girl_rounded, color: red),
      'kodomo' => _WordVisualSpec(icon: Icons.child_care_rounded, color: gold),
      'isha' =>
        _WordVisualSpec(icon: Icons.medical_services_rounded, color: red),

      // Places & directions
      'ie' || 'uchi' => _WordVisualSpec(icon: Icons.home_rounded, color: gold),
      'ue' => _WordVisualSpec(icon: Icons.arrow_upward_rounded, color: indigo),
      'eki' => _WordVisualSpec(icon: Icons.subway_rounded, color: indigo),
      'nihon' => _WordVisualSpec(icon: Icons.flag_rounded, color: red),
      'heya' => _WordVisualSpec(icon: Icons.meeting_room_rounded, color: gold),
      'mado' => _WordVisualSpec(icon: Icons.window_rounded, color: indigo),
      'mise' => _WordVisualSpec(icon: Icons.storefront_rounded, color: green),
      'machi' =>
        _WordVisualSpec(icon: Icons.location_city_rounded, color: indigo),
      'kuni' => _WordVisualSpec(icon: Icons.public_rounded, color: green),
      'michi' => _WordVisualSpec(icon: Icons.alt_route_rounded, color: gold),
      'hoteru' => _WordVisualSpec(icon: Icons.hotel_rounded, color: indigo),
      'toire' => _WordVisualSpec(icon: Icons.wc_rounded, color: indigo),
      'doa' =>
        _WordVisualSpec(icon: Icons.door_front_door_rounded, color: gold),

      // Nature
      'yama' => _WordVisualSpec(icon: Icons.landscape_rounded, color: green),
      'ike' ||
      'kawa' ||
      'umi' =>
        _WordVisualSpec(icon: Icons.waves_rounded, color: indigo),
      'sora' => _WordVisualSpec(icon: Icons.cloud_queue_rounded, color: indigo),
      'hana' ||
      'sakura' =>
        _WordVisualSpec(icon: Icons.local_florist_rounded, color: red),
      'hoshi' => _WordVisualSpec(icon: Icons.star_rounded, color: gold),
      'tsuki' => _WordVisualSpec(icon: Icons.nightlight_round, color: gold),
      'yuki' => _WordVisualSpec(icon: Icons.ac_unit_rounded, color: indigo),
      'mori' => _WordVisualSpec(icon: Icons.forest_rounded, color: green),
      'shima' => _WordVisualSpec(icon: Icons.terrain_rounded, color: green),
      'ame' => _WordVisualSpec(icon: Icons.water_drop_rounded, color: indigo),
      'kaze' => _WordVisualSpec(icon: Icons.air_rounded, color: indigo),
      'kumo' => _WordVisualSpec(icon: Icons.cloud_rounded, color: indigo),

      // Animals
      'neko' ||
      'inu' ||
      'usagi' ||
      'kuma' ||
      'panda' ||
      'raion' ||
      'saru' ||
      'uma' ||
      'ushi' ||
      'kirin' =>
        _WordVisualSpec(icon: Icons.pets_rounded, color: gold),
      'tori' =>
        _WordVisualSpec(icon: Icons.flutter_dash_rounded, color: indigo),
      'tako' ||
      'iruka' ||
      'kingyo' ||
      'kame' =>
        _WordVisualSpec(icon: Icons.water_rounded, color: indigo),
      'mushi' => _WordVisualSpec(icon: Icons.bug_report_rounded, color: green),

      // Food & drink
      'mizu' => _WordVisualSpec(icon: Icons.water_drop_rounded, color: indigo),
      'ocha' ||
      'miruku' ||
      'gyuunyuu' =>
        _WordVisualSpec(icon: Icons.local_cafe_rounded, color: green),
      'wain' => _WordVisualSpec(icon: Icons.wine_bar_rounded, color: red),
      'gohan' ||
      'sushi' ||
      'pasuta' ||
      'sarada' =>
        _WordVisualSpec(icon: Icons.ramen_dining_rounded, color: gold),
      'sakana' => _WordVisualSpec(icon: Icons.set_meal_rounded, color: indigo),
      'niku' => _WordVisualSpec(icon: Icons.kebab_dining_rounded, color: red),
      'tamago' => _WordVisualSpec(icon: Icons.egg_rounded, color: gold),
      'yasai' => _WordVisualSpec(icon: Icons.eco_rounded, color: green),
      'kudamono' ||
      'ringo' ||
      'mikan' ||
      'ichigo' ||
      'suika' ||
      'tomato' ||
      'banana' ||
      'meron' ||
      'remon' ||
      'orenji' =>
        _WordVisualSpec(icon: Icons.apple_rounded, color: red),
      'aisu' => _WordVisualSpec(icon: Icons.icecream_rounded, color: gold),
      'pan' => _WordVisualSpec(icon: Icons.bakery_dining_rounded, color: gold),
      'piza' => _WordVisualSpec(icon: Icons.local_pizza_rounded, color: red),

      // Body & clothes
      'atama' ||
      'kao' =>
        _WordVisualSpec(icon: Icons.face_rounded, color: gold),
      'kuchi' =>
        _WordVisualSpec(icon: Icons.sentiment_satisfied_rounded, color: red),
      'mimi' => _WordVisualSpec(icon: Icons.hearing_rounded, color: indigo),
      'ashi' =>
        _WordVisualSpec(icon: Icons.directions_walk_rounded, color: indigo),
      'kutsu' => _WordVisualSpec(icon: Icons.hiking_rounded, color: gold),
      'shatsu' ||
      'zubon' ||
      'nekutai' ||
      'botan' =>
        _WordVisualSpec(icon: Icons.checkroom_rounded, color: indigo),

      // Transport
      'kuruma' =>
        _WordVisualSpec(icon: Icons.directions_car_rounded, color: red),
      'densha' => _WordVisualSpec(icon: Icons.train_rounded, color: indigo),
      'jitensha' =>
        _WordVisualSpec(icon: Icons.pedal_bike_rounded, color: green),
      'fune' =>
        _WordVisualSpec(icon: Icons.directions_boat_rounded, color: indigo),
      'basu' =>
        _WordVisualSpec(icon: Icons.directions_bus_rounded, color: gold),

      // Time & seasons
      'asa' ||
      'hiru' =>
        _WordVisualSpec(icon: Icons.wb_sunny_rounded, color: gold),
      'yoru' => _WordVisualSpec(icon: Icons.dark_mode_rounded, color: indigo),
      'kinou' => _WordVisualSpec(icon: Icons.history_rounded, color: indigo),
      'kyou' ||
      'ima' =>
        _WordVisualSpec(icon: Icons.today_rounded, color: green),
      'ashita' =>
        _WordVisualSpec(icon: Icons.fast_forward_rounded, color: indigo),
      'mainichi' =>
        _WordVisualSpec(icon: Icons.calendar_month_rounded, color: gold),
      'haru' => _WordVisualSpec(icon: Icons.local_florist_rounded, color: red),
      'natsu' => _WordVisualSpec(icon: Icons.light_mode_rounded, color: gold),
      'aki' => _WordVisualSpec(icon: Icons.park_rounded, color: red),
      'fuyu' => _WordVisualSpec(icon: Icons.ac_unit_rounded, color: indigo),

      // School & things
      'sensei' ||
      'gakusei' ||
      'kurasu' =>
        _WordVisualSpec(icon: Icons.school_rounded, color: indigo),
      'benkyou' ||
      'hon' =>
        _WordVisualSpec(icon: Icons.menu_book_rounded, color: gold),
      'eigo' ||
      'nihongo' =>
        _WordVisualSpec(icon: Icons.translate_rounded, color: indigo),
      'enpitsu' ||
      'pen' =>
        _WordVisualSpec(icon: Icons.edit_rounded, color: gold),
      'tsukue' => _WordVisualSpec(icon: Icons.desk_rounded, color: gold),
      'isu' => _WordVisualSpec(icon: Icons.chair_rounded, color: gold),
      'memo' => _WordVisualSpec(icon: Icons.sticky_note_2_rounded, color: gold),
      'kasa' => _WordVisualSpec(icon: Icons.umbrella_rounded, color: indigo),
      'tokei' => _WordVisualSpec(icon: Icons.schedule_rounded, color: gold),
      'denwa' => _WordVisualSpec(icon: Icons.call_rounded, color: green),
      'shashin' ||
      'kamera' =>
        _WordVisualSpec(icon: Icons.photo_camera_rounded, color: indigo),
      'kaban' => _WordVisualSpec(icon: Icons.work_rounded, color: gold),
      'okane' => _WordVisualSpec(icon: Icons.payments_rounded, color: green),
      'terebi' => _WordVisualSpec(icon: Icons.tv_rounded, color: indigo),
      'rajio' => _WordVisualSpec(icon: Icons.radio_rounded, color: gold),
      'sumaho' =>
        _WordVisualSpec(icon: Icons.smartphone_rounded, color: indigo),
      'naifu' => _WordVisualSpec(icon: Icons.restaurant_rounded, color: red),
      'masuku' => _WordVisualSpec(icon: Icons.masks_rounded, color: indigo),

      // Leisure
      'anime' => _WordVisualSpec(icon: Icons.movie_rounded, color: red),
      'piano' => _WordVisualSpec(icon: Icons.piano_rounded, color: gold),
      'tenisu' =>
        _WordVisualSpec(icon: Icons.sports_tennis_rounded, color: green),
      'gorufu' =>
        _WordVisualSpec(icon: Icons.sports_golf_rounded, color: green),

      // Adjectives
      'ookii' =>
        _WordVisualSpec(icon: Icons.open_in_full_rounded, color: indigo),
      'chiisai' =>
        _WordVisualSpec(icon: Icons.close_fullscreen_rounded, color: indigo),
      'atsui' => _WordVisualSpec(icon: Icons.whatshot_rounded, color: red),
      'samui' => _WordVisualSpec(icon: Icons.ac_unit_rounded, color: indigo),
      'takai' => _WordVisualSpec(icon: Icons.trending_up_rounded, color: gold),
      'yasui' => _WordVisualSpec(icon: Icons.sell_rounded, color: green),
      'oishii' =>
        _WordVisualSpec(icon: Icons.restaurant_menu_rounded, color: gold),
      'ii' => _WordVisualSpec(icon: Icons.thumb_up_rounded, color: green),
      'atarashii' =>
        _WordVisualSpec(icon: Icons.auto_awesome_rounded, color: gold),
      'furui' =>
        _WordVisualSpec(icon: Icons.hourglass_bottom_rounded, color: indigo),
      'suki' => _WordVisualSpec(icon: Icons.favorite_rounded, color: red),
      'kirai' => _WordVisualSpec(icon: Icons.thumb_down_rounded, color: red),
      'genki' => _WordVisualSpec(icon: Icons.bolt_rounded, color: gold),

      // Verbs
      'taberu' => _WordVisualSpec(icon: Icons.restaurant_rounded, color: gold),
      'nomu' => _WordVisualSpec(icon: Icons.local_drink_rounded, color: indigo),
      'miru' => _WordVisualSpec(icon: Icons.visibility_rounded, color: indigo),
      'kiku' => _WordVisualSpec(icon: Icons.headphones_rounded, color: indigo),
      'yomu' => _WordVisualSpec(icon: Icons.menu_book_rounded, color: gold),
      'kaku' => _WordVisualSpec(icon: Icons.draw_rounded, color: indigo),
      'hanasu' =>
        _WordVisualSpec(icon: Icons.chat_bubble_rounded, color: green),
      'iku' =>
        _WordVisualSpec(icon: Icons.directions_run_rounded, color: green),
      'kuru' => _WordVisualSpec(icon: Icons.login_rounded, color: indigo),
      'kaeru' => _WordVisualSpec(icon: Icons.home_rounded, color: gold),
      'neru' => _WordVisualSpec(icon: Icons.hotel_rounded, color: indigo),
      'okiru' => _WordVisualSpec(icon: Icons.alarm_rounded, color: gold),
      'au' => _WordVisualSpec(icon: Icons.handshake_rounded, color: green),
      'kau' => _WordVisualSpec(icon: Icons.shopping_bag_rounded, color: gold),
      'aruku' =>
        _WordVisualSpec(icon: Icons.directions_walk_rounded, color: green),
      'oyogu' => _WordVisualSpec(icon: Icons.pool_rounded, color: indigo),
      'matsu' =>
        _WordVisualSpec(icon: Icons.hourglass_top_rounded, color: gold),

      // Default clean emblem
      _ => _WordVisualSpec(icon: Icons.translate_rounded, color: indigo),
    };
  }
}

class _WordVisualSpec {
  const _WordVisualSpec({
    this.icon,
    this.swatch,
    this.label,
    required this.color,
  });

  final IconData? icon;
  final Color? swatch;
  final String? label;
  final Color color;
}
