/// Çalışma süresi ve deneme sonuçlarının kime açık olduğu — dört bağımsız anahtar.
/// Kişinin (veli/öğretmen) iki anahtarı da kapalıysa o kişiye hiçbir şey açık değildir.
class StudySharingChoice {
  const StudySharingChoice({
    this.studyTeacher = false,
    this.testsTeacher = false,
    this.studyParent = false,
    this.testsParent = false,
  });

  final bool studyTeacher;
  final bool testsTeacher;
  final bool studyParent;
  final bool testsParent;

  bool get teacherOn => studyTeacher || testsTeacher;
  bool get parentOn => studyParent || testsParent;

  StudySharingChoice copyWith({
    bool? studyTeacher,
    bool? testsTeacher,
    bool? studyParent,
    bool? testsParent,
  }) => StudySharingChoice(
    studyTeacher: studyTeacher ?? this.studyTeacher,
    testsTeacher: testsTeacher ?? this.testsTeacher,
    studyParent: studyParent ?? this.studyParent,
    testsParent: testsParent ?? this.testsParent,
  );

  @override
  bool operator ==(Object other) =>
      other is StudySharingChoice &&
      other.studyTeacher == studyTeacher &&
      other.testsTeacher == testsTeacher &&
      other.studyParent == studyParent &&
      other.testsParent == testsParent;

  @override
  int get hashCode =>
      Object.hash(studyTeacher, testsTeacher, studyParent, testsParent);
}

/// M15-3: Girişte diğer oturumlara ne olacağı.
enum SessionTerminationPolicy {
  keepLatest(1, 'Tüm cihazlarda açık kal', 'Birden fazla cihazda aynı anda oturum açabilirsin.'),
  terminateOtherSessions(2, 'Yalnız son cihazda kal', 'Yeni giriş yaptığında diğer oturumlar kapanır.');

  const SessionTerminationPolicy(this.value, this.label, this.description);

  final int value;
  final String label;
  final String description;

  static SessionTerminationPolicy fromName(String? name) =>
      name == 'TerminateOtherSessions'
      ? SessionTerminationPolicy.terminateOtherSessions
      : SessionTerminationPolicy.keepLatest;
}

/// Kullanıcının bildirim/gizlilik/güvenlik ayarları (M15-1).
/// `sharing` burada **salt okunur** (rızayla AND'li sunucu değeri); ayrı uçtan yönetilir.
class UserSettings {
  const UserSettings({
    required this.userId,
    required this.pushNotificationsEnabled,
    required this.emailNotificationsEnabled,
    required this.upcomingLessonReminderEnabled,
    required this.homeworkReminderEnabled,
    required this.paymentReminderEnabled,
    required this.weeklySummaryEnabled,
    required this.sharing,
    required this.sessionTerminationPolicy,
  });

  final String userId;
  final bool pushNotificationsEnabled;
  final bool emailNotificationsEnabled;
  final bool upcomingLessonReminderEnabled;
  final bool homeworkReminderEnabled;
  final bool paymentReminderEnabled;
  final bool weeklySummaryEnabled;
  final StudySharingChoice sharing;
  final SessionTerminationPolicy sessionTerminationPolicy;

  UserSettings copyWith({
    bool? pushNotificationsEnabled,
    bool? emailNotificationsEnabled,
    bool? upcomingLessonReminderEnabled,
    bool? homeworkReminderEnabled,
    bool? paymentReminderEnabled,
    bool? weeklySummaryEnabled,
    SessionTerminationPolicy? sessionTerminationPolicy,
  }) {
    return UserSettings(
      userId: userId,
      pushNotificationsEnabled:
          pushNotificationsEnabled ?? this.pushNotificationsEnabled,
      emailNotificationsEnabled:
          emailNotificationsEnabled ?? this.emailNotificationsEnabled,
      upcomingLessonReminderEnabled:
          upcomingLessonReminderEnabled ?? this.upcomingLessonReminderEnabled,
      homeworkReminderEnabled:
          homeworkReminderEnabled ?? this.homeworkReminderEnabled,
      paymentReminderEnabled:
          paymentReminderEnabled ?? this.paymentReminderEnabled,
      weeklySummaryEnabled: weeklySummaryEnabled ?? this.weeklySummaryEnabled,
      sharing: sharing,
      sessionTerminationPolicy:
          sessionTerminationPolicy ?? this.sessionTerminationPolicy,
    );
  }
}

abstract interface class SettingsRepository {
  /// Dört paylaşım bayrağını tek istekte yazar (rıza sürümüyle birlikte).
  Future<void> setStudySharing(
    String userId, {
    required StudySharingChoice choice,
    required String consentVersion,
  });

  /// Kullanıcının ayarlarını getirir. Kayıt yoksa backend **varsayılan** döner (404 değil).
  Future<UserSettings> load(String userId);

  /// Bildirim/gizlilik/güvenlik tercihlerini kaydeder (upsert).
  Future<UserSettings> save(String userId, UserSettings settings);
}
