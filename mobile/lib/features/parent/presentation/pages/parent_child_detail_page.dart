import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/widgets/teacher_conversation_picker.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_state.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_widgets.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/cubit/student_report_cubit.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/widgets/report_charts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/not_shared_card.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/session_required_view.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class ParentChildDetailPage extends StatelessWidget {
  const ParentChildDetailPage({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context) {
    final userId = context.select((AuthCubit c) => c.state.session?.userId);
    if (userId == null) {
      // D-17: Sahte kullanici sentinel'i yok — oturum yoksa veri de yok.
      return const SessionRequiredView();
    }

    return BlocProvider<ParentCubit>(
      create: (_) => ParentCubit.create()..focusChild(userId, studentId),
      child: RoleScaffold(
        semanticTitle: AppLocalizations.of(context).p21parent_detail,
        body: SafeArea(
          top: false,
          child: BlocBuilder<ParentCubit, ParentState>(
            builder: (context, state) {
              if (state.isLoading || state.dashboardLoading) {
                return const LoadingStateView();
              }
              if (state.accessDenied) {
                return EmptyStateView(
                  title: AppLocalizations.of(context).p21parent_accessEnded,
                  subtitle: AppLocalizations.of(context).p21parent_childrenHint,
                );
              }
              if (state.status == ParentStatus.error ||
                  state.errorMessage != null) {
                return ErrorStateView(
                  message:
                      state.errorMessage ??
                      AppLocalizations.of(context).p20parent_error,
                  onRetry: () =>
                      context.read<ParentCubit>().focusChild(userId, studentId),
                );
              }
              final dashboard = state.dashboard;
              if (dashboard == null) {
                return EmptyStateView(
                  title: AppLocalizations.of(context).p20parent_error,
                  subtitle: AppLocalizations.of(context).p21parent_accessEnded,
                );
              }
              return _DetailBody(dashboard: dashboard, studentId: studentId);
            },
          ),
        ),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.dashboard, required this.studentId});

  final ChildDashboard dashboard;
  final String studentId;

  @override
  Widget build(BuildContext context) {
    final study = dashboard.study;
    final lessons = dashboard.lessons;
    final assignments = dashboard.assignments;
    final dateFormat = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    );
    final l10n = AppLocalizations.of(context);
    final childName = dashboard.childDisplayName ?? l10n.finance_ogrenci;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: <Widget>[
        Text(
          dashboard.childDisplayName ??
              AppLocalizations.of(context).finance_ogrenci,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        TeacherConversationPicker(studentId: studentId),
        const SizedBox(height: 16),
        if (!study.isShared)
          NotSharedCard(
            title: l10n.p21parent_study,
            icon: Icons.timer_rounded,
            message: l10n.share_studyHidden(childName),
          )
        else
          ParentCard(
            title: AppLocalizations.of(context).p21parent_study,
            icon: Icons.timer_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _InlineMetric(
                        value: formatMinutes(context, study.weeklyStudyMinutes),
                        label: AppLocalizations.of(context).p21parent_thisWeek,
                      ),
                    ),
                    Expanded(
                      child: _InlineMetric(
                        value: AppLocalizations.of(
                          context,
                        ).p20parent_days(study.streakDays),
                        label: AppLocalizations.of(context).p20parent_streak,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (study.hasData && study.weeklyBreakdownMinutes.isNotEmpty)
                  ParentWeeklyBars(minutesPerDay: study.weeklyBreakdownMinutes)
                else
                  Text(
                    AppLocalizations.of(context).p21parent_noStudy,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        _ChildProgressSection(
          studentId: studentId,
          studyShared: study.isShared,
          testsShared: dashboard.tests.isShared,
        ),
        const SizedBox(height: 14),
        if (!dashboard.tests.isShared)
          NotSharedCard(
            title: l10n.share_testsTitle,
            icon: Icons.assignment_turned_in_outlined,
            iconColor: _testsAccent,
            message: l10n.share_testsHidden(childName),
          )
        else
          _ChildTestsCard(tests: dashboard.tests),
        const SizedBox(height: 14),
        ParentCard(
          title: AppLocalizations.of(context).p20parent_lessons,
          icon: Icons.menu_book_rounded,
          iconColor: AppColors.accentGreen,
          child: Column(
            children: <Widget>[
              _DetailRow(
                label: AppLocalizations.of(context).p20parent_completedLessons,
                value: '${lessons.completedLessonCount}',
              ),
              _DetailRow(
                label: AppLocalizations.of(context).p20parent_plannedLessons,
                value: '${lessons.plannedLessonCount}',
              ),
              _DetailRow(
                label: AppLocalizations.of(context).p21parent_lastLesson,
                value: lessons.lastLessonCompletedAtUtc != null
                    ? dateFormat.format(
                        lessons.lastLessonCompletedAtUtc!.toLocal(),
                      )
                    : '—',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ParentCard(
          title: AppLocalizations.of(context).p20parent_assignments,
          icon: Icons.assignment_rounded,
          iconColor: AppColors.accentOrange,
          child: Column(
            children: <Widget>[
              _DetailRow(
                label: AppLocalizations.of(context).p20parent_totalAssignments,
                value: '${assignments.totalCount}',
              ),
              _DetailRow(
                label: AppLocalizations.of(context).p20parent_completed,
                value: '${assignments.completedCount}',
              ),
              _DetailRow(
                label: AppLocalizations.of(context).p20parent_openAssignments,
                value: '${assignments.openCount}',
                valueColor: assignments.openCount > 0
                    ? AppColors.accentRed
                    : AppColors.accentGreen,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ParentPaymentSection(dashboard: dashboard),
      ],
    );
  }
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

const Color _testsAccent = Color(0xFF6B3FD8);

/// Velinin çocuğuna ait haftalık çalışma ve ders bazlı net grafikleri.
///
/// Yetki **onaylı veli bağı**yla, gizlilik öğrencinin paylaşım ayarıyla sunucuda
/// uygulanır; hangi türün paylaşıldığı panodan ([studyShared] / [testsShared])
/// gelir ve paylaşılmayan tür için grafik hiç çizilmez. İkisi de kapalıysa
/// bu bölüm boştur — yerini paylaşılmıyor kartları alır.
class _ChildProgressSection extends StatelessWidget {
  const _ChildProgressSection({
    required this.studentId,
    required this.studyShared,
    required this.testsShared,
  });

  final String studentId;
  final bool studyShared;
  final bool testsShared;

  @override
  Widget build(BuildContext context) {
    if (!studyShared && !testsShared) return const SizedBox.shrink();
    return BlocProvider<StudentReportCubit>(
      create: (_) => StudentReportCubit.create()..load(studentId),
      child: BlocBuilder<StudentReportCubit, StudentReportState>(
        builder: (context, state) {
          if (state.isLoading || state.status == ReportingStatus.initial) {
            return ParentCard(
              title: AppLocalizations.of(context).p21parent_progress,
              icon: Icons.insights_rounded,
              iconColor: AppColors.accentTeal,
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }

          final showWeeks = studyShared && state.weeks.isNotEmpty;
          final showNet = testsShared && state.performance.isNotEmpty;
          if (state.status == ReportingStatus.failure ||
              (!showWeeks && !showNet)) {
            return ParentCard(
              title: AppLocalizations.of(context).p21parent_progress,
              icon: Icons.insights_rounded,
              iconColor: AppColors.accentTeal,
              child: Text(
                state.status == ReportingStatus.failure
                    ? (state.errorMessage ??
                          AppLocalizations.of(context).p21parent_noProgress)
                    : AppLocalizations.of(context).p21parent_noProgress,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            );
          }

          return Column(
            children: <Widget>[
              if (showWeeks)
                ParentCard(
                  title: AppLocalizations.of(context).p20parent_weekly,
                  icon: Icons.timeline_rounded,
                  iconColor: AppColors.accentTeal,
                  child: WeeklyStudyBarChart(weeks: state.weeks),
                ),
              if (showNet) ...<Widget>[
                if (showWeeks) const SizedBox(height: 14),
                ParentCard(
                  title: AppLocalizations.of(context).p21parent_subjectNet,
                  icon: Icons.school_rounded,
                  iconColor: AppColors.accentBlue,
                  child: SubjectNetChart(performance: state.performance),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Velinin çocuğunun son denemeleri (en çok 5 satır; sunucu zaten 5'e kırpar).
class _ChildTestsCard extends StatelessWidget {
  const _ChildTestsCard({required this.tests});

  final ChildTests tests;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final dateFormat = DateFormat('d MMM EEEE', locale);
    final netFormat = NumberFormat.decimalPattern(locale)
      ..maximumFractionDigits = 2;
    final rows = tests.items.take(5).toList();

    return ParentCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.assignment_turned_in_outlined,
                size: 18,
                color: _testsAccent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.share_testsTitle,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                l10n.share_last5,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                l10n.share_noTests,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            for (var i = 0; i < rows.length; i++)
              Container(
                constraints: const BoxConstraints(minHeight: 52),
                decoration: BoxDecoration(
                  border: i == 0
                      ? null
                      : const Border(top: BorderSide(color: Color(0xFFF0F2F5))),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            rows[i].title,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 20 / 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            dateFormat.format(rows[i].takenOnUtc.toLocal()),
                            style: const TextStyle(
                              fontSize: 12,
                              height: 16 / 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      l10n.share_netValue(netFormat.format(rows[i].net)),
                      style: const TextStyle(
                        fontSize: 16,
                        height: 20 / 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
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
