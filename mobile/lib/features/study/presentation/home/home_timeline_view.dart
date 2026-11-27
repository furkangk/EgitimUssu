import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/home_timeline.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Ç7 zaman çizelgesi (başlıksız): yaklaşan dersler + ödevler tek listede.
/// Dersler hata verirse sessizce atlanır; ödev hatası satır içi gösterilir.
class HomeTimelineView extends StatefulWidget {
  const HomeTimelineView({super.key, required this.studentId});

  final String studentId;

  @override
  State<HomeTimelineView> createState() => _HomeTimelineViewState();
}

class _HomeTimelineViewState extends State<HomeTimelineView> {
  List<LessonSchedule> _lessons = const <LessonSchedule>[];
  List<AssignmentItem> _assignments = const <AssignmentItem>[];
  bool _loaded = false;
  String? _assignmentError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loaded = false;
      _assignmentError = null;
    });
    List<LessonSchedule> lessons = const <LessonSchedule>[];
    List<AssignmentItem> assignments = const <AssignmentItem>[];
    String? error;
    try {
      lessons = await injector<SchedulingRepository>().listStudentLessons(
        studentId: widget.studentId,
      );
    } on Object {
      // Yaklaşan ders opsiyoneldir; sessizce atla.
    }
    try {
      assignments = await injector<AssignmentRepository>().listByStudent(
        widget.studentId,
      );
    } on Object catch (e) {
      error = e is ApiException
          ? e.message
          : (mounted
                ? AppLocalizations.of(context).study_unableToLoadAssignments
                : '');
    }
    if (!mounted) return;
    setState(() {
      _lessons = lessons;
      _assignments = assignments;
      _assignmentError = error;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<HomeTimelineEntry> entries = buildHomeTimeline(
      lessons: _lessons,
      assignments: _assignments,
      now: DateTime.now(),
      studentId: widget.studentId,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (entries.isEmpty && _assignmentError == null)
          EmptyStateView(
            title: l10n.study_noUpcomingAssignments,
            subtitle: l10n.study_youHaveNoAssignmentsDueSoon,
          ),
        for (var i = 0; i < entries.length; i++)
          _TimelineRow(entry: entries[i], isLast: i == entries.length - 1),
        if (_assignmentError != null)
          ErrorStateView(message: _assignmentError!, onRetry: _load),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.entry, required this.isLast});

  final HomeTimelineEntry entry;
  final bool isLast;

  String _two(int v) => v.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DateTime? at = entry.at;
    final bool isLesson = entry.kind == HomeTimelineKind.lesson;
    final String time = at == null
        ? '—'
        : '${_two(at.hour)}:${_two(at.minute)}';
    final MaterialLocalizations mat = MaterialLocalizations.of(context);
    final String dateText = at == null ? '' : mat.formatShortMonthDay(at);
    final String dayText = switch (entry.dayLabel) {
      HomeDayLabel.today => l10n.stuhome_today,
      HomeDayLabel.tomorrow => l10n.stuhome_tomorrow,
      HomeDayLabel.date => dateText,
      HomeDayLabel.none => l10n.study_noDueDate,
    };
    final String subtitle = isLesson
        ? _lessonSubtitle(l10n)
        : switch (entry.dayLabel) {
            HomeDayLabel.today => l10n.stuhome_dueToday,
            HomeDayLabel.tomorrow => l10n.stuhome_dueTomorrow,
            HomeDayLabel.date => l10n.stuhome_dueOn(dateText),
            HomeDayLabel.none => l10n.stuhome_noDue,
          };
    final Color dotColor = isLesson ? AppColors.primary : AppColors.purpleText;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 52,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    dayText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: entry.dayLabel == HomeDayLabel.tomorrow
                          ? AppColors.warningText
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 20,
            child: Column(
              children: <Widget>[
                const SizedBox(height: 16),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: at == null ? AppColors.surface : dotColor,
                    border: at == null
                        ? Border.all(color: AppColors.textMuted, width: 2)
                        : null,
                  ),
                ),
                if (!isLast)
                  Expanded(child: Container(width: 2, color: AppColors.border)),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
              child: _EntryCard(
                entry: entry,
                subtitle: subtitle,
                pillLabel: isLesson
                    ? l10n.stuhome_lesson
                    : l10n.stuhome_assignment,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _lessonSubtitle(AppLocalizations l10n) {
    final String base = l10n.stuhome_privateLesson;
    final String? format = switch (entry.lessonFormat) {
      'Online' => l10n.stuhome_online,
      'InPerson' => l10n.stuhome_inPerson,
      _ => entry.subtitle.isEmpty ? null : entry.subtitle,
    };
    return format == null ? base : '$base · $format';
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.subtitle,
    required this.pillLabel,
  });

  final HomeTimelineEntry entry;
  final String subtitle;
  final String pillLabel;

  @override
  Widget build(BuildContext context) {
    final bool isLesson = entry.kind == HomeTimelineKind.lesson;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () =>
            isLesson ? context.go(entry.route) : context.push(entry.route),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isLesson
                      ? AppColors.primaryLight
                      : AppColors.purpleSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  pillLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isLesson ? AppColors.primary : AppColors.purpleText,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
