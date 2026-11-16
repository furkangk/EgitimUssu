import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_bottom_nav.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_page_header.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class TeacherProgramShell extends StatelessWidget {
  const TeacherProgramShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppPageHeader(title: l10n.nav_program),
                  const SizedBox(height: 12),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(
                        value: 0,
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text(l10n.nav_calendar),
                      ),
                      ButtonSegment(
                        value: 1,
                        icon: const Icon(Icons.list_rounded),
                        label: Text(l10n.nav_lessons),
                      ),
                    ],
                    selected: {navigationShell.currentIndex},
                    showSelectedIcon: false,
                    onSelectionChanged: (selected) =>
                        navigationShell.goBranch(selected.single),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TeacherProgramScope(
                activeIndex: navigationShell.currentIndex,
                child: navigationShell,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(current: AppNavTab.schedule),
    );
  }
}

class TeacherProgramScope extends InheritedWidget {
  const TeacherProgramScope({
    super.key,
    required this.activeIndex,
    required super.child,
  });
  final int activeIndex;

  static bool isActive(BuildContext context, int index) =>
      context
          .dependOnInheritedWidgetOfExactType<TeacherProgramScope>()
          ?.activeIndex ==
      index;

  @override
  bool updateShouldNotify(TeacherProgramScope oldWidget) =>
      activeIndex != oldWidget.activeIndex;
}
