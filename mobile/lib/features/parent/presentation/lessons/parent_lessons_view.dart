import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/lessons/parent_lessons_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Veli Dersler sayfasının gövdesi (VD1): sıradaki ders öne çıkar, altında
/// sonraki dersler, son ders ve öğretmen notları.
class ParentLessonsView extends StatelessWidget {
  const ParentLessonsView({super.key, required this.dashboard, this.now});

  final ChildDashboard dashboard;

  /// Testler için sabit saat; verilmezse cihaz saati.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final clock = now ?? DateTime.now();
    final upcoming = dashboard.upcomingLessons;
    final last = dashboard.lastLesson;
    final notes = dashboard.teacherNotes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (upcoming.isEmpty)
          const _NoLessonsCard()
        else
          _NextLessonCard(lesson: upcoming.first, now: clock),
        if (upcoming.length > 1) ...<Widget>[
          const SizedBox(height: 14),
          _UpcomingList(lessons: upcoming.skip(1).toList(), now: clock),
        ],
        if (last != null) ...<Widget>[
          const SizedBox(height: 14),
          _LastLessonCard(
            lesson: last,
            completedCount: dashboard.lessons.completedLessonCount,
          ),
        ],
        if (notes.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          _TeacherNotesCard(notes: notes),
        ],
      ],
    );
  }
}

BoxDecoration _cardDecoration({double radius = 20}) => BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: AppColors.border),
  boxShadow: AppShadows.soft,
);

({Color background, Color foreground}) _subjectColors(String subject) {
  const palette = <({Color background, Color foreground})>[
    (background: AppColors.primaryLight, foreground: AppColors.primary),
    (background: AppColors.infoSurface, foreground: AppColors.infoText),
    (background: AppColors.purpleSurface, foreground: AppColors.purpleText),
    (background: AppColors.tealSurface, foreground: AppColors.tealText),
  ];
  return palette[subjectTileIndex(subject)];
}

String _countdownLabel(AppLocalizations l10n, LessonCountdown c) =>
    switch (c.kind) {
      LessonCountdownKind.now => l10n.parentLessons_now,
      LessonCountdownKind.minutes => l10n.parentLessons_inMinutes(c.value),
      LessonCountdownKind.hours => l10n.parentLessons_inHours(c.value),
      LessonCountdownKind.tomorrow => l10n.parentLessons_tomorrow,
      LessonCountdownKind.days => l10n.parentLessons_inDays(c.value),
    };

String _durationLabel(AppLocalizations l10n, DateTime start, DateTime end) {
  final d = lessonDuration(start, end);
  if (d.hours == 0) return l10n.parentLessons_minutes(d.minutes);
  if (d.minutes == 0) return l10n.parentLessons_hours(d.hours);
  return l10n.parentLessons_hoursMinutes(d.hours, d.minutes);
}

String _timeRange(String locale, DateTime start, DateTime end) {
  final f = DateFormat.Hm(locale);
  return '${f.format(start)} – ${f.format(end)}';
}

/// Ders günü ve numarası; dokunulmaz, ekran okuyucudan gizli.
class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.date,
    required this.subject,
    required this.large,
  });

  final DateTime date;
  final String subject;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final locale = AppLocalizations.of(context).localeName;
    final colors = _subjectColors(subject);
    return ExcludeSemantics(
      child: Container(
        width: large ? 60 : 48,
        height: large ? 64 : 52,
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(large ? 14 : 12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(
              '${date.day}',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: large ? 22 : 18,
                height: 1,
                fontWeight: FontWeight.w800,
                color: colors.foreground,
              ),
            ),
            SizedBox(height: large ? 5 : 4),
            Text(
              DateFormat('EEE', locale).format(date).toUpperCase(),
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: large ? 11 : 10,
                height: 1,
                letterSpacing: 0.4,
                fontWeight: FontWeight.w700,
                color: colors.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NextLessonCard extends StatelessWidget {
  const _NextLessonCard({required this.lesson, required this.now});

  final ChildUpcomingLesson lesson;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final start = lesson.startAtUtc.toLocal();
    final end = lesson.endAtUtc.toLocal();
    final dayText = DateFormat('EEEE d MMMM', locale).format(start);
    final dayLine = switch (dayRelation(start, now)) {
      DayRelation.today => l10n.parentLessons_today(dayText),
      DayRelation.tomorrow => l10n.parentLessons_tomorrowDate(dayText),
      DayRelation.other => dayText,
    };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.parentLessons_next,
                  style: const TextStyle(
                    fontSize: 12,
                    letterSpacing: 0.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningSurfaceStrong,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _countdownLabel(
                      l10n,
                      lessonCountdown(start: start, now: now),
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warningText,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              _DateTile(date: start, subject: lesson.subject, large: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      lesson.subject,
                      style: const TextStyle(
                        fontSize: 22,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dayLine,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.schedule_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _timeRange(locale, start, end),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _durationLabel(l10n, start, end),
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingList extends StatelessWidget {
  const _UpcomingList({required this.lessons, required this.now});

  final List<ChildUpcomingLesson> lessons;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: _SectionHeading(
            icon: Icons.calendar_today_rounded,
            title: l10n.parentLessons_upcoming,
          ),
        ),
        for (final lesson in lessons) ...<Widget>[
          const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final start = lesson.startAtUtc.toLocal();
              final end = lesson.endAtUtc.toLocal();
              final dayText = DateFormat('EEEE d MMMM', locale).format(start);
              final day = switch (dayRelation(start, now)) {
                DayRelation.today => l10n.parentLessons_today(dayText),
                DayRelation.tomorrow => l10n.parentLessons_tomorrowDate(
                  dayText,
                ),
                DayRelation.other => dayText,
              };
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: _cardDecoration(radius: 16),
                child: Row(
                  children: <Widget>[
                    _DateTile(
                      date: start,
                      subject: lesson.subject,
                      large: false,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            lesson.subject,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$day · ${_timeRange(locale, start, end)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _LastLessonCard extends StatelessWidget {
  const _LastLessonCard({required this.lesson, required this.completedCount});

  final ChildLastLesson lesson;
  final int completedCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final completed = lesson.completedOnUtc?.toLocal();
    final label = completed == null
        ? null
        : l10n.parentLessons_last(
            DateFormat('EEEE, d MMMM', l10n.localeName).format(completed),
          );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              ExcludeSemantics(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.successSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 20,
                    color: AppColors.successText,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (label != null)
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    const SizedBox(height: 3),
                    Text(
                      lesson.topicTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (completedCount > 0) ...<Widget>[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            Text(
              l10n.parentLessons_completedTotal(completedCount),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TeacherNotesCard extends StatelessWidget {
  const _TeacherNotesCard({required this.notes});

  final List<ChildTeacherNote> notes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dateFormat = DateFormat('d MMMM', l10n.localeName);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _SectionHeading(
            icon: Icons.description_outlined,
            title: l10n.parentLessons_notes,
          ),
          for (var i = 0; i < notes.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 25, color: AppColors.border),
            if (i == 0) const SizedBox(height: 12),
            Text(
              notes[i].content,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              dateFormat.format(notes[i].createdOnUtc.toLocal()),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NoLessonsCard extends StatelessWidget {
  const _NoLessonsCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.calendar_today_rounded,
                size: 22,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.parentLessons_emptyTitle,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.parentLessons_emptyBody,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
