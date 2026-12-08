import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/gallery/presentation/gallery_screen.dart';
import 'package:auditor_lib/src/features/home/presentation/home_screen.dart';
import 'package:auditor_lib/src/features/settings/presentation/settings_screen.dart';
import 'package:auditor_lib/src/features/usage/presentation/usage_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum _Tab { home, captures, usage, settings }

/// The frame around the main screens: a bottom bar on a phone, a rail on
/// anything wider. A screen the platform cannot serve is not listed at all.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  _Tab _current = _Tab.home;

  /// A screen is built when it is first opened and kept afterwards, so the
  /// start shows one screen and each screen keeps its scroll position.
  final Set<_Tab> _opened = {_Tab.home};

  void _select(_Tab tab) => setState(() {
    _current = tab;
    _opened.add(tab);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final tabs = [
      _Tab.home,
      _Tab.captures,
      if (capabilities.usageTimeline) _Tab.usage,
      _Tab.settings,
    ];
    final current = tabs.contains(_current) ? _current : _Tab.home;
    final index = tabs.indexOf(current);

    (IconData, IconData, String) describe(_Tab tab) => switch (tab) {
      _Tab.home => (Icons.home_outlined, Icons.home, l10n.navHome),
      _Tab.captures => (
        Icons.photo_library_outlined,
        Icons.photo_library,
        l10n.navCaptures,
      ),
      _Tab.usage => (Icons.timeline_outlined, Icons.timeline, l10n.navUsage),
      _Tab.settings => (
        Icons.settings_outlined,
        Icons.settings,
        l10n.navSettings,
      ),
    };

    final body = IndexedStack(
      index: index,
      children: [
        for (final tab in tabs)
          if (_opened.contains(tab))
            switch (tab) {
              _Tab.home => HomeScreen(
                onOpenCaptures: () => _select(_Tab.captures),
              ),
              _Tab.captures => const GalleryScreen(),
              _Tab.usage => const UsageScreen(),
              _Tab.settings => const SettingsScreen(),
            }
          else
            const SizedBox.shrink(),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width < Breakpoints.medium) {
          return Scaffold(
            body: body,
            bottomNavigationBar: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => _select(tabs[i]),
              destinations: [
                for (final tab in tabs)
                  NavigationDestination(
                    icon: Icon(describe(tab).$1),
                    selectedIcon: Icon(describe(tab).$2),
                    label: describe(tab).$3,
                  ),
              ],
            ),
          );
        }
        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: (i) => _select(tabs[i]),
                  extended: width >= Breakpoints.expanded,
                  labelType: width >= Breakpoints.expanded
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  destinations: [
                    for (final tab in tabs)
                      NavigationRailDestination(
                        icon: Icon(describe(tab).$1),
                        selectedIcon: Icon(describe(tab).$2),
                        label: Text(describe(tab).$3),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }
}
