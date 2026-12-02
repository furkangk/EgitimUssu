import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';

/// Rozetler (R2) saf hesapları.

/// Sunucu `AchievementCategory` adına göre rozet türü.
enum BadgeKind { streak, studyTime, sessions, tests, other }

BadgeKind badgeKindOf(String category) => switch (category) {
  'Streak' => BadgeKind.streak,
  'StudyTime' => BadgeKind.studyTime,
  'Consistency' => BadgeKind.sessions,
  'TestPerformance' => BadgeKind.tests,
  _ => BadgeKind.other,
};

/// Kazanılmışta 100; kilitlide round(değer / eşik × 100), en çok 99
/// (eşik aşılıp henüz kazanılmamış rozet "%100 ama kilitli" görünmesin).
int badgePercent(StudyAchievement a) {
  if (a.earned) return 100;
  if (a.threshold <= 0) return 0;
  final int p = (a.currentValue / a.threshold * 100).round();
  return p.clamp(0, 99);
}

/// Kalan miktar; kazanılmışta 0, kilitlide en az 1.
int badgeRemaining(StudyAchievement a) {
  if (a.earned) return 0;
  final int left = a.threshold - a.currentValue;
  return left < 1 ? 1 : left;
}

/// `earnedOnUtc` yerel tarihi bugünse `true`.
bool earnedToday(StudyAchievement a, DateTime now) {
  final DateTime? on = a.earnedOnUtc;
  if (!a.earned || on == null) return false;
  final DateTime local = on.toLocal();
  return local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
}

/// Açılışta panelde gösterilecek rozet: en yeni kazanılan (tarihi olan
/// önce); hiç kazanılan yoksa ilerlemesi en yüksek kilitli (eşitlikte liste
/// sırası); liste boşsa null.
StudyAchievement? defaultSpotlight(List<StudyAchievement> items) {
  StudyAchievement? newest;
  for (final StudyAchievement a in items.where(
    (StudyAchievement a) => a.earned,
  )) {
    if (newest == null) {
      newest = a;
      continue;
    }
    final DateTime? best = newest.earnedOnUtc;
    final DateTime? cur = a.earnedOnUtc;
    if (cur != null && (best == null || cur.isAfter(best))) newest = a;
  }
  if (newest != null) return newest;
  StudyAchievement? top;
  for (final StudyAchievement a in items) {
    if (top == null || badgePercent(a) > badgePercent(top)) top = a;
  }
  return top;
}
