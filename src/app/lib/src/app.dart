import 'package:material_ui/material_ui.dart';

import 'screens/grammar_screen.dart';
import 'screens/home_screen.dart';
import 'screens/mini_words_screen.dart';
import 'screens/review_session_screen.dart';
import 'screens/settings_screen.dart';
import 'state/app_controller.dart';
import 'theme/shirube_theme.dart';

class ShirubeApp extends StatefulWidget {
  const ShirubeApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<ShirubeApp> createState() => _ShirubeAppState();
}

class _ShirubeAppState extends State<ShirubeApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  int _tabIndex = 0;
  bool _checkedInitialRoute = false;
  bool _announcedUpdate = false;

  void _announceLaunchUpdate() {
    final c = widget.controller;
    final update = c.launchDetectedUpdate;
    if (_announcedUpdate || update == null) return;
    _announcedUpdate = true;
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(c.t('update.available',
            <String, Object>{'version': update.latestVersion})),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: c.t('update.view'),
          onPressed: () => setState(() => _tabIndex = 3),
        ),
      ),
    );
  }

  void _checkWidgetDeepLink() {
    if (_checkedInitialRoute || !widget.controller.isLoaded) return;
    _checkedInitialRoute = true;
    widget.controller.consumeInitialWidgetRoute().then((route) {
      if (route == 'review' && _navKey.currentState != null) {
        _navKey.currentState!.push<void>(
          MaterialPageRoute<void>(
            builder: (_) => ReviewSessionScreen(controller: widget.controller),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        if (c.isLoaded && !_checkedInitialRoute) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _checkWidgetDeepLink());
        }
        if (c.launchDetectedUpdate != null && !_announcedUpdate) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _announceLaunchUpdate());
        }
        final lightThemeId = c.themeId == ShirubeThemeId.light
            ? ShirubeThemeId.light
            : ShirubeThemeId.washi;
        final darkThemeId = c.themeId == ShirubeThemeId.dark
            ? ShirubeThemeId.dark
            : ShirubeThemeId.sumiOled;

        return MaterialApp(
          navigatorKey: _navKey,
          scaffoldMessengerKey: _messengerKey,
          title: 'Shirube',
          debugShowCheckedModeBanner: false,
          theme: c.followSystemTheme
              ? ShirubeTheme.build(lightThemeId)
              : ShirubeTheme.build(c.themeId),
          darkTheme: ShirubeTheme.build(darkThemeId),
          themeMode: c.followSystemTheme ? ThemeMode.system : ThemeMode.light,
          home: !c.isLoaded
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final useRail = constraints.maxWidth >= 760;
                    final body = switch (_tabIndex) {
                      0 => HomeScreen(controller: c),
                      1 => MiniWordsScreen(controller: c),
                      2 => GrammarScreen(controller: c),
                      _ => SettingsScreen(controller: c),
                    };

                    if (useRail) {
                      return Scaffold(
                        body: Row(
                          children: <Widget>[
                            NavigationRail(
                              selectedIndex: _tabIndex,
                              onDestinationSelected: (i) =>
                                  setState(() => _tabIndex = i),
                              labelType: NavigationRailLabelType.all,
                              destinations: <NavigationRailDestination>[
                                NavigationRailDestination(
                                  icon: const Icon(Icons.brush_outlined),
                                  selectedIcon: const Icon(Icons.brush_rounded),
                                  label: Text(c.t('nav.home')),
                                ),
                                NavigationRailDestination(
                                  icon: const Icon(Icons.menu_book_outlined),
                                  selectedIcon:
                                      const Icon(Icons.menu_book_rounded),
                                  label: Text(c.t('nav.words')),
                                ),
                                NavigationRailDestination(
                                  icon: const Icon(Icons.school_outlined),
                                  selectedIcon:
                                      const Icon(Icons.school_rounded),
                                  label: Text(c.t('nav.grammar')),
                                ),
                                NavigationRailDestination(
                                  icon: const Icon(Icons.tune_outlined),
                                  selectedIcon: const Icon(Icons.tune_rounded),
                                  label: Text(c.t('nav.settings')),
                                ),
                              ],
                            ),
                            const VerticalDivider(width: 1),
                            Expanded(child: body),
                          ],
                        ),
                      );
                    }

                    return Scaffold(
                      body: SafeArea(child: body),
                      bottomNavigationBar: NavigationBar(
                        selectedIndex: _tabIndex,
                        onDestinationSelected: (i) =>
                            setState(() => _tabIndex = i),
                        destinations: <NavigationDestination>[
                          NavigationDestination(
                            icon: const Icon(Icons.brush_outlined),
                            selectedIcon: const Icon(Icons.brush_rounded),
                            label: c.t('nav.home'),
                          ),
                          NavigationDestination(
                            icon: const Icon(Icons.menu_book_outlined),
                            selectedIcon: const Icon(Icons.menu_book_rounded),
                            label: c.t('nav.words'),
                          ),
                          NavigationDestination(
                            icon: const Icon(Icons.school_outlined),
                            selectedIcon: const Icon(Icons.school_rounded),
                            label: c.t('nav.grammar'),
                          ),
                          NavigationDestination(
                            icon: const Icon(Icons.tune_outlined),
                            selectedIcon: const Icon(Icons.tune_rounded),
                            label: c.t('nav.settings'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
