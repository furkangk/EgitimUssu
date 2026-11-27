import 'package:egitim_ussu_mobile/shared/widgets/s2_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Öğrenci paneline özgü alt navigasyon. Öğretmen [AppBottomNav] ve veli
/// ParentBottomNav'ından ayrıdır; öğrenci sekmeleri 4-sekme IA'ya göredir
/// (🏠 Çalışma · 📚 Derslerim · 📊 Performans · 👤 Profil) —
/// bkz. `doc/roles/ogrenci_ux.md` §4 ve `doc/pages/study_student.md`.
enum StudentNavTab {
  work(Icons.rocket_launch_rounded, 'Çalışma', '/student-home'),
  lessons(Icons.menu_book_rounded, 'Derslerim', '/student/lessons'),
  performance(Icons.insights_rounded, 'Performans', '/student/performance'),
  profile(Icons.person_rounded, 'Profil', '/student/profile'),
  none(Icons.circle, '', '');

  const StudentNavTab(this.icon, this.label, this.route);

  final IconData icon;
  final String label;
  final String route;
}

class StudentBottomNav extends StatelessWidget {
  const StudentBottomNav({super.key, required this.current});

  final StudentNavTab current;

  static const List<StudentNavTab> _tabs = <StudentNavTab>[
    StudentNavTab.work,
    StudentNavTab.lessons,
    StudentNavTab.performance,
    StudentNavTab.profile,
  ];

  static const Map<StudentNavTab, (IconData, IconData)> _icons =
      <StudentNavTab, (IconData, IconData)>{
        StudentNavTab.work: (Icons.timer_outlined, Icons.timer),
        StudentNavTab.lessons: (Icons.menu_book_outlined, Icons.menu_book),
        StudentNavTab.performance: (Icons.bar_chart_outlined, Icons.bar_chart),
        StudentNavTab.profile: (Icons.person_outline, Icons.person),
      };

  @override
  Widget build(BuildContext context) {
    return S2NavBar(
      items: <S2NavItem>[
        for (final tab in _tabs)
          S2NavItem(
            icon: _icons[tab]!.$1,
            selectedIcon: _icons[tab]!.$2,
            label: tab.label,
            selected: tab == current,
            onTap: () => context.go(tab.route),
          ),
      ],
    );
  }
}
