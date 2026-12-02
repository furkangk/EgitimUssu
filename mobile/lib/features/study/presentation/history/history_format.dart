import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:intl/intl.dart';

/// Çalışma geçmişi (G3) metin biçimleri.

/// "Bugün" / "Dün" / "24 Kasım".
String historyDayLabel(
  AppLocalizations l10n,
  String locale,
  DateTime day,
  DateTime now,
) {
  final DateTime today = dayOf(now);
  final DateTime key = dayOf(day);
  final int diff = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(key.year, key.month, key.day)).inDays;
  if (diff == 0) return l10n.hist_today;
  if (diff == 1) return l10n.hist_yesterday;
  return DateFormat('d MMMM', locale).format(key);
}

/// "Perşembe".
String historyWeekday(String locale, DateTime day) =>
    DateFormat.EEEE(locale).format(day);

/// "14:20" (yerel).
String historyClock(String locale, DateTime utc) =>
    DateFormat.Hm(locale).format(utc.toLocal());

/// Net: gereksiz ondalık yok, yerel ondalık ayırıcı ("22,5" / "26").
String formatNet(double value, String locale) =>
    NumberFormat('0.##', locale).format(value);

/// "Matematik · Türev" ya da konusuzsa "Matematik".
String historyTitle(String subject, String? topic) {
  final String t = (topic ?? '').trim();
  return t.isEmpty ? subject : '$subject · $t';
}

String sessionTitle(StudySession s) => historyTitle(s.subject, s.topic);

String testTitle(TestResult t) => historyTitle(t.subject, t.topic);

bool isManualSession(StudySession s) => s.source == 'Manual';

/// Sunucu tür kodu → görünen ad (bilinmeyen kod olduğu gibi gösterilir).
String testTypeLabel(AppLocalizations l10n, String type) => switch (type) {
  'General' => l10n.hist_typeGeneral,
  'Branch' => l10n.hist_typeBranch,
  'Subject' => l10n.hist_typeSubject,
  'Topic' => l10n.hist_typeTopic,
  _ => type,
};
