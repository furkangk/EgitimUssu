import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/settings/domain/settings_contracts.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// P05 Task 5 (D-14): Ayar ekranları gerçek backend'e bağlı. Kritik davranış —
/// anahtar **iyimser** güncellenir; sunucu reddederse eski değere dönülür.
void main() {
  test('sharing withdrawal reads effective server state after a failed settings write',()async{
    final r=_SharingFailure();final c=SettingsCubit(r);await c.load('user-1');expect(c.state.settings?.sharing.studyTeacher,true);
    final ok=await c.setStudySharing(const StudySharingChoice());expect(ok,isFalse);expect(c.state.settings?.sharing.studyTeacher,false);expect(c.state.errorMessage,'Settings failed');expect(r.writes,1);await c.close();
  });

  group('SettingsCubit', () {
    test('load ayarlari doldurur', () async {
      final repository = _FakeSettingsRepository(_settings());
      final cubit = SettingsCubit(repository);

      await cubit.load('user-1');

      expect(cubit.state.status, SettingsStatus.loaded);
      expect(cubit.state.settings?.homeworkReminderEnabled, isTrue);
      expect(repository.loadedUserIds, ['user-1']);
      await cubit.close();
    });

    test('load hata verirse failure olur', () async {
      final repository = _FakeSettingsRepository(_settings(), loadError: true);
      final cubit = SettingsCubit(repository);

      await cubit.load('user-1');

      expect(cubit.state.status, SettingsStatus.failure);
      expect(cubit.state.errorMessage, isNotNull);
      await cubit.close();
    });

    test('toggle iyimser gunceller ve save cagirir', () async {
      final repository = _FakeSettingsRepository(_settings());
      final cubit = SettingsCubit(repository);
      await cubit.load('user-1');

      await cubit.setHomeworkReminderEnabled(false);

      expect(cubit.state.settings?.homeworkReminderEnabled, isFalse);
      expect(repository.savedSettings.single.homeworkReminderEnabled, isFalse);
      expect(cubit.state.status, SettingsStatus.loaded);
      await cubit.close();
    });

    test('save hata verirse eski degere donulur ve hata mesaji gosterilir', () async {
      final repository = _FakeSettingsRepository(_settings(), saveError: true);
      final cubit = SettingsCubit(repository);
      await cubit.load('user-1');

      await cubit.setHomeworkReminderEnabled(false);

      expect(cubit.state.settings?.homeworkReminderEnabled, isTrue);
      expect(cubit.state.errorMessage, isNotNull);
      await cubit.close();
    });

    test('setStudySharing dört bayrağı repoya geçirir', () async {
      final repository = _FakeSettingsRepository(_settings());
      final cubit = SettingsCubit(repository);
      await cubit.load('user-1');
      const choice = StudySharingChoice(
        studyTeacher: true,
        testsTeacher: false,
        studyParent: false,
        testsParent: true,
      );

      final ok = await cubit.setStudySharing(choice);
      expect(ok, isTrue);

      expect(repository.sharingWrites.single, choice);
      expect(repository.sharingVersions.single, 'v0-taslak');
      await cubit.close();
    });

    test('oturum politikasi degisimi de kaydedilir', () async {
      final repository = _FakeSettingsRepository(_settings());
      final cubit = SettingsCubit(repository);
      await cubit.load('user-1');

      await cubit.setSessionTerminationPolicy(
        SessionTerminationPolicy.terminateOtherSessions,
      );

      expect(
        repository.savedSettings.single.sessionTerminationPolicy,
        SessionTerminationPolicy.terminateOtherSessions,
      );
      await cubit.close();
    });

    test('yukleme yapilmadan toggle cagrilirsa istek gitmez', () async {
      final repository = _FakeSettingsRepository(_settings());
      final cubit = SettingsCubit(repository);

      await cubit.setHomeworkReminderEnabled(false);

      expect(repository.savedSettings, isEmpty);
      await cubit.close();
    });
  });
}

UserSettings _settings() => const UserSettings(
  userId: 'user-1',
  pushNotificationsEnabled: true,
  emailNotificationsEnabled: true,
  upcomingLessonReminderEnabled: true,
  homeworkReminderEnabled: true,
  paymentReminderEnabled: true,
  weeklySummaryEnabled: true,
  sharing: StudySharingChoice(),
  sessionTerminationPolicy: SessionTerminationPolicy.keepLatest,
);

class _FakeSettingsRepository implements SettingsRepository {
  final List<StudySharingChoice> sharingWrites = <StudySharingChoice>[];
  final List<String> sharingVersions = <String>[];
  @override
  Future<void> setStudySharing(
    String userId, {
    required StudySharingChoice choice,
    required String consentVersion,
  }) async {
    sharingWrites.add(choice);
    sharingVersions.add(consentVersion);
  }

  _FakeSettingsRepository(
    this._settings, {
    this.loadError = false,
    this.saveError = false,
  });

  final UserSettings _settings;
  final bool loadError;
  final bool saveError;

  final List<String> loadedUserIds = <String>[];
  final List<UserSettings> savedSettings = <UserSettings>[];

  @override
  Future<UserSettings> load(String userId) async {
    loadedUserIds.add(userId);
    if (loadError) {
      throw const ApiException(message: 'Ayarlar yuklenemedi.');
    }
    return _settings;
  }

  @override
  Future<UserSettings> save(String userId, UserSettings settings) async {
    if (saveError) {
      throw const ApiException(message: 'Ayar kaydedilemedi.');
    }
    savedSettings.add(settings);
    return settings;
  }
}

class _SharingFailure implements SettingsRepository {
 bool granted=true;int writes=0;
 @override Future<UserSettings> load(String userId)async=>UserSettings(userId:userId,pushNotificationsEnabled:true,emailNotificationsEnabled:true,upcomingLessonReminderEnabled:true,homeworkReminderEnabled:true,paymentReminderEnabled:true,weeklySummaryEnabled:true,sharing:StudySharingChoice(studyTeacher:granted),sessionTerminationPolicy:SessionTerminationPolicy.keepLatest);
 @override Future<void> setStudySharing(String userId,{required StudySharingChoice choice,required String consentVersion})async{writes++;granted=false;throw const ApiException(message:'Settings failed');}
 @override Future<UserSettings> save(String userId,UserSettings s)async=>s;
}
