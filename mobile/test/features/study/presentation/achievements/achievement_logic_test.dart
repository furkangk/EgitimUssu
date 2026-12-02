import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_format.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

StudyAchievement _a(
  String code,
  String category,
  int threshold,
  int current, {
  bool earned = false,
  DateTime? earnedOnUtc,
  String description = 'Sunucu açıklaması.',
}) => StudyAchievement(
  code: code,
  title: code,
  description: description,
  category: category,
  threshold: threshold,
  earned: earned,
  currentValue: current,
  earnedOnUtc: earnedOnUtc,
);

void main() {
  final AppLocalizations l10n = lookupAppLocalizations(const Locale('tr'));

  test('badgeKindOf sunucu kategorilerini eşler', () {
    expect(badgeKindOf('Streak'), BadgeKind.streak);
    expect(badgeKindOf('StudyTime'), BadgeKind.studyTime);
    expect(badgeKindOf('Consistency'), BadgeKind.sessions);
    expect(badgeKindOf('TestPerformance'), BadgeKind.tests);
    expect(badgeKindOf('Goal'), BadgeKind.other);
    expect(badgeKindOf(''), BadgeKind.other);
  });

  test('badgePercent: yuvarlar, kilitlide en çok 99, kazanılmışta 100', () {
    expect(badgePercent(_a('h50', 'StudyTime', 3000, 1840)), 61);
    expect(badgePercent(_a('s30', 'Streak', 30, 7)), 23);
    expect(badgePercent(_a('t', 'Streak', 30, 31)), 99);
    expect(badgePercent(_a('t', 'Streak', 30, 0)), 0);
    expect(badgePercent(_a('e', 'Streak', 3, 0, earned: true)), 100);
  });

  test('badgeRemaining eksiye düşmez, kilitlide en az 1', () {
    expect(badgeRemaining(_a('h50', 'StudyTime', 3000, 1840)), 1160);
    expect(badgeRemaining(_a('t', 'Streak', 30, 31)), 1);
    expect(badgeRemaining(_a('e', 'Streak', 3, 5, earned: true)), 0);
  });

  test('earnedToday yerel güne bakar', () {
    final DateTime now = DateTime(2026, 11, 26, 15, 40);
    expect(
      earnedToday(
        _a(
          'x',
          'Streak',
          7,
          7,
          earned: true,
          earnedOnUtc: DateTime(2026, 11, 26, 9).toUtc(),
        ),
        now,
      ),
      isTrue,
    );
    expect(
      earnedToday(
        _a(
          'y',
          'Streak',
          3,
          7,
          earned: true,
          earnedOnUtc: DateTime(2026, 9, 18, 20).toUtc(),
        ),
        now,
      ),
      isFalse,
    );
    expect(earnedToday(_a('z', 'Streak', 3, 7, earned: true), now), isFalse);
  });

  test(
    'defaultSpotlight: en yeni kazanılan; yoksa en yüksek yüzdeli kilitli',
    () {
      final List<StudyAchievement> items = <StudyAchievement>[
        _a(
          'first',
          'Consistency',
          1,
          1,
          earned: true,
          earnedOnUtc: DateTime.utc(2026, 9, 3),
        ),
        _a(
          's7',
          'Streak',
          7,
          7,
          earned: true,
          earnedOnUtc: DateTime.utc(2026, 11, 26),
        ),
        _a('old', 'Streak', 3, 7, earned: true),
        _a('h50', 'StudyTime', 3000, 1840),
      ];
      expect(defaultSpotlight(items)?.code, 's7');

      final List<StudyAchievement> fresh = <StudyAchievement>[
        _a('first', 'Consistency', 1, 0),
        _a('s3', 'Streak', 3, 0),
      ];
      expect(defaultSpotlight(fresh)?.code, 'first');

      final List<StudyAchievement> locked = <StudyAchievement>[
        _a('t10', 'TestPerformance', 10, 6),
        _a('h50', 'StudyTime', 3000, 1840),
      ];
      expect(defaultSpotlight(locked)?.code, 'h50');
      expect(defaultSpotlight(const <StudyAchievement>[]), isNull);
    },
  );

  test('metinler: nasıl, kalan, birim', () {
    final StudyAchievement h50 = _a('h50', 'StudyTime', 3000, 1840);
    expect(badgeHow(l10n, h50), 'Toplam 50 saat çalış.');
    expect(badgeLeft(l10n, h50), '19 sa 20 dk daha');
    expect(badgeAmount(l10n, BadgeKind.studyTime, 1840), '30 sa 40 dk');
    expect(badgeAmount(l10n, BadgeKind.studyTime, 3000), '50 sa');

    final StudyAchievement t10 = _a('t10', 'TestPerformance', 10, 6);
    expect(badgeHow(l10n, t10), '10 deneme gir.');
    expect(badgeLeft(l10n, t10), '4 deneme daha');
    expect(
      badgeHow(l10n, _a('t1', 'TestPerformance', 1, 0)),
      'İlk denemeni gir.',
    );
    // Eşik 1'de "1 deneme daha" eklenmez; nasıl cümlesi yeterli.
    expect(badgeLeft(l10n, _a('t1', 'TestPerformance', 1, 0)), '');
    expect(badgeLeft(l10n, _a('s1', 'Consistency', 1, 0)), '');

    expect(
      badgeHow(l10n, _a('s1', 'Consistency', 1, 0)),
      'İlk çalışma seansını tamamla.',
    );
    expect(
      badgeHow(l10n, _a('s10', 'Consistency', 10, 4)),
      '10 çalışma seansı tamamla.',
    );
    expect(badgeLeft(l10n, _a('s10', 'Consistency', 10, 4)), '6 seans daha');

    final StudyAchievement s30 = _a('s30', 'Streak', 30, 7);
    expect(badgeHow(l10n, s30), '30 gün üst üste çalış.');
    expect(badgeLeft(l10n, s30), '23 gün daha');
    expect(badgeAmount(l10n, BadgeKind.streak, 7), '7 gün');

    final StudyAchievement goal = _a(
      'g',
      'Goal',
      5,
      2,
      description: 'Hedefe ulaş.',
    );
    expect(badgeHow(l10n, goal), 'Hedefe ulaş.');
    expect(badgeLeft(l10n, goal), '');
    expect(badgeAmount(l10n, BadgeKind.other, 2), '2');
  });
}
