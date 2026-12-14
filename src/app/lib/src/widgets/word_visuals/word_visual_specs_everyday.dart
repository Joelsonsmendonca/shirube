import 'package:material_ui/material_ui.dart';

import '../../theme/shirube_theme.dart';
import 'word_visual_spec.dart';

WordVisualSpec everydayVisualSpec(String slug, ShirubePalette palette) {
  final red = palette.hankoSeal;
  final indigo = palette.accentIndigo;
  final green = palette.strokeOverlayMatch;
  final gold = palette.streakGold;

  return switch (slug) {
    // Nature
    'yama' => WordVisualSpec(icon: Icons.landscape_rounded, color: green),
    'ike' ||
    'kawa' ||
    'umi' =>
      WordVisualSpec(icon: Icons.waves_rounded, color: indigo),
    'sora' => WordVisualSpec(icon: Icons.cloud_queue_rounded, color: indigo),
    'hana' ||
    'sakura' =>
      WordVisualSpec(icon: Icons.local_florist_rounded, color: red),
    'hoshi' => WordVisualSpec(icon: Icons.star_rounded, color: gold),
    'tsuki' => WordVisualSpec(icon: Icons.nightlight_round, color: gold),
    'yuki' => WordVisualSpec(icon: Icons.ac_unit_rounded, color: indigo),
    'mori' => WordVisualSpec(icon: Icons.forest_rounded, color: green),
    'shima' => WordVisualSpec(icon: Icons.terrain_rounded, color: green),
    'ame' => WordVisualSpec(icon: Icons.water_drop_rounded, color: indigo),
    'kaze' => WordVisualSpec(icon: Icons.air_rounded, color: indigo),
    'kumo' => WordVisualSpec(icon: Icons.cloud_rounded, color: indigo),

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
      WordVisualSpec(icon: Icons.pets_rounded, color: gold),
    'tori' => WordVisualSpec(icon: Icons.flutter_dash_rounded, color: indigo),
    'tako' ||
    'iruka' ||
    'kingyo' ||
    'kame' =>
      WordVisualSpec(icon: Icons.water_rounded, color: indigo),
    'mushi' => WordVisualSpec(icon: Icons.bug_report_rounded, color: green),

    // Food & drink
    'mizu' => WordVisualSpec(icon: Icons.water_drop_rounded, color: indigo),
    'ocha' ||
    'miruku' ||
    'gyuunyuu' =>
      WordVisualSpec(icon: Icons.local_cafe_rounded, color: green),
    'wain' => WordVisualSpec(icon: Icons.wine_bar_rounded, color: red),
    'gohan' ||
    'sushi' ||
    'pasuta' ||
    'sarada' =>
      WordVisualSpec(icon: Icons.ramen_dining_rounded, color: gold),
    'sakana' => WordVisualSpec(icon: Icons.set_meal_rounded, color: indigo),
    'niku' => WordVisualSpec(icon: Icons.kebab_dining_rounded, color: red),
    'tamago' => WordVisualSpec(icon: Icons.egg_rounded, color: gold),
    'yasai' => WordVisualSpec(icon: Icons.eco_rounded, color: green),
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
      WordVisualSpec(icon: Icons.apple_rounded, color: red),
    'aisu' => WordVisualSpec(icon: Icons.icecream_rounded, color: gold),
    'pan' => WordVisualSpec(icon: Icons.bakery_dining_rounded, color: gold),
    'piza' => WordVisualSpec(icon: Icons.local_pizza_rounded, color: red),

    // Body & clothes
    'atama' || 'kao' => WordVisualSpec(icon: Icons.face_rounded, color: gold),
    'kuchi' =>
      WordVisualSpec(icon: Icons.sentiment_satisfied_rounded, color: red),
    'mimi' => WordVisualSpec(icon: Icons.hearing_rounded, color: indigo),
    'ashi' =>
      WordVisualSpec(icon: Icons.directions_walk_rounded, color: indigo),
    'kutsu' => WordVisualSpec(icon: Icons.hiking_rounded, color: gold),
    'shatsu' ||
    'zubon' ||
    'nekutai' ||
    'botan' =>
      WordVisualSpec(icon: Icons.checkroom_rounded, color: indigo),

    // Transport
    'kuruma' => WordVisualSpec(icon: Icons.directions_car_rounded, color: red),
    'densha' => WordVisualSpec(icon: Icons.train_rounded, color: indigo),
    'jitensha' => WordVisualSpec(icon: Icons.pedal_bike_rounded, color: green),
    'fune' =>
      WordVisualSpec(icon: Icons.directions_boat_rounded, color: indigo),
    'basu' => WordVisualSpec(icon: Icons.directions_bus_rounded, color: gold),

    // Time & seasons
    'asa' ||
    'hiru' =>
      WordVisualSpec(icon: Icons.wb_sunny_rounded, color: gold),
    'yoru' => WordVisualSpec(icon: Icons.dark_mode_rounded, color: indigo),
    'kinou' => WordVisualSpec(icon: Icons.history_rounded, color: indigo),
    'kyou' || 'ima' => WordVisualSpec(icon: Icons.today_rounded, color: green),
    'ashita' => WordVisualSpec(icon: Icons.fast_forward_rounded, color: indigo),
    'mainichi' =>
      WordVisualSpec(icon: Icons.calendar_month_rounded, color: gold),
    'haru' => WordVisualSpec(icon: Icons.local_florist_rounded, color: red),
    'natsu' => WordVisualSpec(icon: Icons.light_mode_rounded, color: gold),
    'aki' => WordVisualSpec(icon: Icons.park_rounded, color: red),
    'fuyu' => WordVisualSpec(icon: Icons.ac_unit_rounded, color: indigo),

    // School & things
    'sensei' ||
    'gakusei' ||
    'kurasu' =>
      WordVisualSpec(icon: Icons.school_rounded, color: indigo),
    'benkyou' ||
    'hon' =>
      WordVisualSpec(icon: Icons.menu_book_rounded, color: gold),
    'eigo' ||
    'nihongo' =>
      WordVisualSpec(icon: Icons.translate_rounded, color: indigo),
    'enpitsu' || 'pen' => WordVisualSpec(icon: Icons.edit_rounded, color: gold),
    'tsukue' => WordVisualSpec(icon: Icons.desk_rounded, color: gold),
    'isu' => WordVisualSpec(icon: Icons.chair_rounded, color: gold),
    'memo' => WordVisualSpec(icon: Icons.sticky_note_2_rounded, color: gold),
    'kasa' => WordVisualSpec(icon: Icons.umbrella_rounded, color: indigo),
    'tokei' => WordVisualSpec(icon: Icons.schedule_rounded, color: gold),
    'denwa' => WordVisualSpec(icon: Icons.call_rounded, color: green),
    'shashin' ||
    'kamera' =>
      WordVisualSpec(icon: Icons.photo_camera_rounded, color: indigo),
    'kaban' => WordVisualSpec(icon: Icons.work_rounded, color: gold),
    'okane' => WordVisualSpec(icon: Icons.payments_rounded, color: green),
    'terebi' => WordVisualSpec(icon: Icons.tv_rounded, color: indigo),
    'rajio' => WordVisualSpec(icon: Icons.radio_rounded, color: gold),
    'sumaho' => WordVisualSpec(icon: Icons.smartphone_rounded, color: indigo),
    'naifu' => WordVisualSpec(icon: Icons.restaurant_rounded, color: red),
    'masuku' => WordVisualSpec(icon: Icons.masks_rounded, color: indigo),

    // Leisure
    'anime' => WordVisualSpec(icon: Icons.movie_rounded, color: red),
    'piano' => WordVisualSpec(icon: Icons.piano_rounded, color: gold),
    'tenisu' => WordVisualSpec(icon: Icons.sports_tennis_rounded, color: green),
    'gorufu' => WordVisualSpec(icon: Icons.sports_golf_rounded, color: green),

    // Adjectives
    'ookii' => WordVisualSpec(icon: Icons.open_in_full_rounded, color: indigo),
    'chiisai' =>
      WordVisualSpec(icon: Icons.close_fullscreen_rounded, color: indigo),
    'atsui' => WordVisualSpec(icon: Icons.whatshot_rounded, color: red),
    'samui' => WordVisualSpec(icon: Icons.ac_unit_rounded, color: indigo),
    'takai' => WordVisualSpec(icon: Icons.trending_up_rounded, color: gold),
    'yasui' => WordVisualSpec(icon: Icons.sell_rounded, color: green),
    'oishii' =>
      WordVisualSpec(icon: Icons.restaurant_menu_rounded, color: gold),
    'ii' => WordVisualSpec(icon: Icons.thumb_up_rounded, color: green),
    'atarashii' =>
      WordVisualSpec(icon: Icons.auto_awesome_rounded, color: gold),
    'furui' =>
      WordVisualSpec(icon: Icons.hourglass_bottom_rounded, color: indigo),
    'suki' => WordVisualSpec(icon: Icons.favorite_rounded, color: red),
    'kirai' => WordVisualSpec(icon: Icons.thumb_down_rounded, color: red),
    'genki' => WordVisualSpec(icon: Icons.bolt_rounded, color: gold),

    // Verbs
    'taberu' => WordVisualSpec(icon: Icons.restaurant_rounded, color: gold),
    'nomu' => WordVisualSpec(icon: Icons.local_drink_rounded, color: indigo),
    'miru' => WordVisualSpec(icon: Icons.visibility_rounded, color: indigo),
    'kiku' => WordVisualSpec(icon: Icons.headphones_rounded, color: indigo),
    'yomu' => WordVisualSpec(icon: Icons.menu_book_rounded, color: gold),
    'kaku' => WordVisualSpec(icon: Icons.draw_rounded, color: indigo),
    'hanasu' => WordVisualSpec(icon: Icons.chat_bubble_rounded, color: green),
    'iku' => WordVisualSpec(icon: Icons.directions_run_rounded, color: green),
    'kuru' => WordVisualSpec(icon: Icons.login_rounded, color: indigo),
    'kaeru' => WordVisualSpec(icon: Icons.home_rounded, color: gold),
    'neru' => WordVisualSpec(icon: Icons.hotel_rounded, color: indigo),
    'okiru' => WordVisualSpec(icon: Icons.alarm_rounded, color: gold),
    'au' => WordVisualSpec(icon: Icons.handshake_rounded, color: green),
    'kau' => WordVisualSpec(icon: Icons.shopping_bag_rounded, color: gold),
    'aruku' =>
      WordVisualSpec(icon: Icons.directions_walk_rounded, color: green),
    'oyogu' => WordVisualSpec(icon: Icons.pool_rounded, color: indigo),
    'matsu' => WordVisualSpec(icon: Icons.hourglass_top_rounded, color: gold),

    // Default clean emblem
    _ => WordVisualSpec(icon: Icons.translate_rounded, color: indigo),
  };
}
