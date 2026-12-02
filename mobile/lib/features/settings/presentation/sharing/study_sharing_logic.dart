import 'package:egitim_ussu_mobile/features/settings/domain/settings_contracts.dart';

enum SharingSwitch { studyParent, testsParent, studyTeacher, testsTeacher }

enum SharingAudience { parent, teacher }

extension SharingSwitchX on SharingSwitch {
  SharingAudience get audience =>
      this == SharingSwitch.studyParent || this == SharingSwitch.testsParent
      ? SharingAudience.parent
      : SharingAudience.teacher;

  bool valueIn(StudySharingChoice c) => switch (this) {
    SharingSwitch.studyParent => c.studyParent,
    SharingSwitch.testsParent => c.testsParent,
    SharingSwitch.studyTeacher => c.studyTeacher,
    SharingSwitch.testsTeacher => c.testsTeacher,
  };

  StudySharingChoice setIn(StudySharingChoice c, bool v) => switch (this) {
    SharingSwitch.studyParent => c.copyWith(studyParent: v),
    SharingSwitch.testsParent => c.copyWith(testsParent: v),
    SharingSwitch.studyTeacher => c.copyWith(studyTeacher: v),
    SharingSwitch.testsTeacher => c.copyWith(testsTeacher: v),
  };
}

class SharingToggleResult {
  const SharingToggleResult({
    required this.next,
    required this.needsConsent,
    this.closedAudience,
  });

  /// Uygulanacak değer. `needsConsent` doğruysa henüz **uygulanmamış** (= mevcut) değerdir.
  final StudySharingChoice next;

  /// Kişinin iki anahtarı da kapalıyken biri açılıyor: onay sayfası gerekir.
  final bool needsConsent;

  /// Kişinin son açık anahtarı kapandı.
  final SharingAudience? closedAudience;
}

bool _audienceOn(StudySharingChoice c, SharingAudience a) =>
    a == SharingAudience.parent ? c.parentOn : c.teacherOn;

SharingToggleResult toggleSharing(StudySharingChoice current, SharingSwitch sw) {
  final audience = sw.audience;
  final wasOn = sw.valueIn(current);
  if (!wasOn && !_audienceOn(current, audience)) {
    return SharingToggleResult(next: current, needsConsent: true);
  }
  final next = sw.setIn(current, !wasOn);
  return SharingToggleResult(
    next: next,
    needsConsent: false,
    closedAudience: wasOn && !_audienceOn(next, audience) ? audience : null,
  );
}
