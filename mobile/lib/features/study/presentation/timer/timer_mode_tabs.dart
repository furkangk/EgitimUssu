import 'package:egitim_ussu_mobile/features/study/presentation/widgets/underline_tab_bar.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Kronometre ekranının iki görünümü (K6).
enum TimerMode { stopwatch, records }

/// "Kronometre · Kayıtlarım" alt çizgili sekme şeridi ([UnderlineTabBar]).
class TimerModeTabs extends StatelessWidget {
  const TimerModeTabs({super.key, required this.mode, required this.onChanged});

  final TimerMode mode;
  final ValueChanged<TimerMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return UnderlineTabBar(
      labels: <String>[l10n.krono_tabStopwatch, l10n.krono_tabRecords],
      selected: mode.index,
      onChanged: (int i) => onChanged(TimerMode.values[i]),
    );
  }
}
