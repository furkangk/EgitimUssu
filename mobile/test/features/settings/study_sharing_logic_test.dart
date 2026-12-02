import 'package:egitim_ussu_mobile/features/settings/domain/settings_contracts.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/sharing/study_sharing_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('açık kişide ikinci anahtar onay istemez', () {
    final r = toggleSharing(
      const StudySharingChoice(studyParent: true),
      SharingSwitch.testsParent,
    );
    expect(r.needsConsent, isFalse);
    expect(r.next.testsParent, isTrue);
    expect(r.next.studyParent, isTrue);
    expect(r.closedAudience, isNull);
  });

  test('kapalı kişide ilk açılış onay ister', () {
    const current = StudySharingChoice();
    final r = toggleSharing(current, SharingSwitch.studyTeacher);
    expect(r.needsConsent, isTrue);
    expect(r.next, current);
  });

  test('kapalı kişide ilk açılış diğer kişiyi etkilemez', () {
    final r = toggleSharing(
      const StudySharingChoice(studyParent: true),
      SharingSwitch.testsTeacher,
    );
    expect(r.needsConsent, isTrue);
  });

  test('son açık anahtar kapanınca kişi kapandı', () {
    final r = toggleSharing(
      const StudySharingChoice(studyParent: true),
      SharingSwitch.studyParent,
    );
    expect(r.needsConsent, isFalse);
    expect(r.next.parentOn, isFalse);
    expect(r.closedAudience, SharingAudience.parent);
  });

  test('iki açıktan biri kapanınca kişi kapanmaz', () {
    final r = toggleSharing(
      const StudySharingChoice(studyTeacher: true, testsTeacher: true),
      SharingSwitch.testsTeacher,
    );
    expect(r.closedAudience, isNull);
    expect(r.next.studyTeacher, isTrue);
    expect(r.next.testsTeacher, isFalse);
  });
}
