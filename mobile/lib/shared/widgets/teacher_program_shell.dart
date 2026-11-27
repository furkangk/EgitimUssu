import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_bottom_nav.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class TeacherProgramShell extends StatelessWidget {
  const TeacherProgramShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Takvim/Dersler secici yalniz bu iki segment kokunde gorunur; ayni dalda
    // acilan alt sayfalarda (odeme bildirimleri, ders talepleri) gizlenir.
    final path = GoRouterState.of(context).uri.path;
    final showSegments = path == '/scheduling' || path == '/lesson-sessions';
    return RoleScaffold(
      semanticTitle: l10n.nav_program,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (showSegments)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
