import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart'
    show homeDuration;
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';

/// Rozetler (R2) yerelleştirilmiş metinleri. Sunucu yalnız kazanılmış hâlin
/// açıklamasını ("10 deneme girdin.") verir; kilitli rozetin "nasıl
/// kazanılır" ve "kalan" metinleri tür + eşik + değerden üretilir.

/// Kilitli rozetin nasıl kazanılacağı ("Toplam 50 saat çalış.").
/// Bilinmeyen türde sunucu açıklaması kullanılır.
String badgeHow(AppLocalizations l10n, StudyAchievement a) {
  final int t = a.threshold;
  return switch (badgeKindOf(a.category)) {
    BadgeKind.streak => l10n.badge_howStreak(t),
    BadgeKind.studyTime => l10n.badge_howStudyTime((t / 60).round()),
    BadgeKind.sessions =>
      t <= 1 ? l10n.badge_howFirstSession : l10n.badge_howSessions(t),
    BadgeKind.tests =>
      t <= 1 ? l10n.badge_howFirstTest : l10n.badge_howTests(t),
    BadgeKind.other => a.description,
  };
}

/// "19 sa 20 dk daha" / "4 deneme daha"; kazanılmış, eşiği 1 olan ("İlk
/// denemeni gir." yeterli) ya da bilinmeyen türde boş metin.
String badgeLeft(AppLocalizations l10n, StudyAchievement a) {
  if (a.earned || a.threshold <= 1) return '';
  final int n = badgeRemaining(a);
  return switch (badgeKindOf(a.category)) {
    BadgeKind.streak => l10n.badge_leftDays(n),
    BadgeKind.studyTime => l10n.badge_leftDuration(homeDuration(l10n, n)),
    BadgeKind.sessions => l10n.badge_leftSessions(n),
    BadgeKind.tests => l10n.badge_leftTests(n),
    BadgeKind.other => '',
  };
}

/// Türün birimiyle miktar ("30 sa 40 dk", "7 gün", "6 deneme").
String badgeAmount(AppLocalizations l10n, BadgeKind kind, int value) =>
    switch (kind) {
      BadgeKind.streak => l10n.badge_days(value),
      BadgeKind.studyTime => homeDuration(l10n, value),
      BadgeKind.sessions => l10n.badge_sessions(value),
      BadgeKind.tests => l10n.badge_tests(value),
      BadgeKind.other => '$value',
    };
