import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/s2_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Tum ana ekranlarda ortak kullanilan alt navigasyon menusu (master page
/// mantigi). Sekme seti, ikonlar, renkler ve hedef rotalar tek yerde
/// tanimlidir; buradaki bir degisiklik tum sayfalara yansir.
///
/// Kullanim: ilgili sayfa yalnizca aktif sekmeyi bildirir:
/// `bottomNavigationBar: const AppBottomNav(current: AppNavTab.home)`.
/// Aktif sekmeye tekrar dokunmak bir sey yapmaz; digerleri `context.go` ile
/// ilgili rotaya gider. Hicbir ana sekmeye karsilik gelmeyen alt sayfalar
/// [AppNavTab.none] kullanir (hicbiri secili gorunmez).
enum AppNavTab {
  home(Icons.home_rounded, 'Ana sayfa', '/dashboard'),
  lessons(Icons.menu_book_rounded, 'Dersler', '/lesson-sessions'),
  students(Icons.groups_rounded, 'Öğrenciler', '/students'),
  schedule(Icons.calendar_month_rounded, 'Program', '/scheduling'),
  finance(Icons.account_balance_wallet_rounded, 'Finans', '/payments'),
  more(Icons.widgets_rounded, 'Diğer', '/more'),

  /// Ana sekmelerden birine karsilik gelmeyen sayfalar icin: menu gosterilir
  /// ama hicbir sekme secili degildir.
  none(Icons.circle, '', '');

  const AppNavTab(this.icon, this.label, this.route);

  final IconData icon;
  final String label;
  final String route;
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.current});

  /// Aktif (secili) sekme. Eslesme yoksa [AppNavTab.none] verilir.
  final AppNavTab current;

  static const List<AppNavTab> _tabs = <AppNavTab>[
    AppNavTab.home,
    AppNavTab.schedule,
    AppNavTab.students,
    AppNavTab.finance,
    AppNavTab.more,
  ];

  static const Map<AppNavTab, (IconData, IconData)> _icons =
      <AppNavTab, (IconData, IconData)>{
        AppNavTab.home: (Icons.home_outlined, Icons.home_rounded),
        AppNavTab.schedule: (
          Icons.calendar_month_outlined,
          Icons.calendar_month,
        ),
        AppNavTab.students: (Icons.group_outlined, Icons.group),
        AppNavTab.finance: (
          Icons.account_balance_wallet_outlined,
          Icons.account_balance_wallet,
        ),
        AppNavTab.more: (Icons.grid_view_outlined, Icons.grid_view_rounded),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return S2NavBar(
      items: <S2NavItem>[
        for (final tab in _tabs)
          () {
            final selected =
                tab == current ||
                (tab == AppNavTab.schedule && current == AppNavTab.lessons);
            final icons = _icons[tab]!;
            return S2NavItem(
              icon: icons.$1,
              selectedIcon: icons.$2,
              label: switch (tab) {
                AppNavTab.home => l10n.nav_home,
                AppNavTab.schedule => l10n.nav_program,
                AppNavTab.students => l10n.nav_students,
                AppNavTab.finance => l10n.nav_finance,
                AppNavTab.more => l10n.nav_more,
                _ => tab.label,
              },
              selected: selected,
              onTap: () => context.go(tab.route),
            );
          }(),
      ],
    );
  }
}
