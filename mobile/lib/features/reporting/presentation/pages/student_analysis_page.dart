import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_chart_card.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_format.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_logic.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_report_row.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_subjects_card.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/cubit/student_report_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/role_header/header_profile_state.dart';
import 'package:egitim_ussu_mobile/shared/widgets/not_shared_card.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// M14-2 / M14-3 / M14-4 · AN3 "Grafik ve eğilim": öğrencinin çalışma analizi.
///
/// Tek grafik (Süre / Çalışma / Test, 8 hafta / 6 ay), derslerde önceki aya göre
/// net oranı ve tek satırlık PDF raporu. Ekran öğrencinin kendisi ve bağlı
/// öğretmen/onaylı veli tarafından açılabilir; yetki ve gizlilik **sunucuda**
/// uygulanır. Paylaşılmayan tür "paylaşmıyor" kartıyla gösterilir.
class StudentAnalysisPage extends StatelessWidget {
  const StudentAnalysisPage({
    super.key,
    required this.studentId,
    this.title,
    this.clock,
    this.fromProgress = false,
  });

  final String studentId;
  final String? title;

  /// Test edilebilirlik için "şimdi".
  final DateTime Function()? clock;

  /// Konu gelişimi (Gelişimim) ekranından açıldıysa "konularına bak" geri döner.
  final bool fromProgress;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String pageTitle = title ?? l10n.analysis_title;
    if (studentId.isEmpty) {
      return RoleScaffold(
        semanticTitle: pageTitle,
        body: EmptyStateView(
          title: l10n.analysis_noStudentTitle,
          subtitle: l10n.analysis_noStudentBody,
        ),
      );
    }
    final DateTime now = (clock ?? DateTime.now)();
    return BlocProvider<StudentReportCubit>(
      create: (_) =>
          StudentReportCubit.create()..load(studentId, from: analysisFrom(now)),
      child: RoleScaffold(
        semanticTitle: pageTitle,
        body: SafeArea(
          top: false,
          child: BlocConsumer<StudentReportCubit, StudentReportState>(
            listenWhen: (StudentReportState a, StudentReportState b) =>
                a.reportStatus != b.reportStatus,
            listener: (BuildContext context, StudentReportState state) {
              final ScaffoldMessengerState messenger = ScaffoldMessenger.of(
                context,
              );
              if (state.reportStatus == ReportingStatus.loaded &&
                  state.openedFilePath != null) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      l10n.analysis_reportDownloaded(
                        state.lastReport?.fileName ?? '',
                      ),
                    ),
                  ),
                );
              } else if (state.reportStatus == ReportingStatus.failure) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      state.errorMessage ?? l10n.analysis_reportFailed,
                    ),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
            builder: (BuildContext context, StudentReportState state) =>
                _AnalysisBody(
                  state: state,
                  studentId: studentId,
                  now: now,
                  fromProgress: fromProgress,
                ),
          ),
        ),
      ),
    );
  }
}

class _AnalysisBody extends StatelessWidget {
  const _AnalysisBody({
    required this.state,
    required this.studentId,
    required this.now,
    required this.fromProgress,
  });

  final StudentReportState state;
  final String studentId;
  final DateTime now;
  final bool fromProgress;

  Future<void> _reload(BuildContext context) => context
      .read<StudentReportCubit>()
      .load(studentId, from: analysisFrom(now));

  /// Alt ekrana gider; dönünce (yeni çalışma ya da test girilmiş olabilir) tazeler.
  /// Paywall'dan dönüşte veri değişmez, tazelenmez. Tazeleme sırasında kartlar
  /// ekranda kalır (seçili ölçü, dönem ve açık ders korunur).
  Future<void> _open(
    BuildContext context,
    String path, {
    bool withStudent = true,
    bool reload = true,
  }) async {
    final StudentReportCubit cubit = context.read<StudentReportCubit>();
    await context.push(
      Uri(
        path: path,
        queryParameters: withStudent
            ? <String, String>{'studentId': studentId}
            : null,
      ).toString(),
    );
    if (reload && !cubit.isClosed) {
      await cubit.load(studentId, from: analysisFrom(now));
    }
  }

  void _openTopics(BuildContext context) {
    if (fromProgress) {
      Navigator.of(context).maybePop();
    } else {
      _open(context, '/student/progress');
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool hasData = state.weeks.isNotEmpty || state.performance.isNotEmpty;
    if (state.status == ReportingStatus.initial ||
        (state.isLoading && !hasData)) {
      return LoadingStateView(message: l10n.analysis_loading);
    }
    if (state.status == ReportingStatus.failure) {
      return ErrorStateView(
        message: state.errorMessage ?? l10n.analysis_loadFailed,
        onRetry: () => _reload(context),
      );
    }

    final String name = l10n.finance_ogrenci;
    final bool study = state.isStudyShared;
    final bool tests = state.isTestsShared;
    final bool empty = !hasData;
    final bool self = _isStudentViewer(context);
    final bool knownFree = _isKnownFree(context);

    final ReportRowMode mode;
    if (!study && !tests) {
      mode = ReportRowMode.blocked;
    } else if (empty) {
      mode = ReportRowMode.empty;
    } else if (knownFree ||
        state.reportStatus == ReportingStatus.premiumRequired) {
      mode = ReportRowMode.plus;
    } else {
      mode = ReportRowMode.open;
    }

    final List<Widget> cards = <Widget>[
      if (!study && !tests)
        NotSharedCard(
          title: l10n.analysis_chartTitle,
          icon: Icons.visibility_off_outlined,
          iconColor: AppColors.textBody,
          message: l10n.analysis_allHidden(name),
        )
      else if (empty && !study)
        NotSharedCard(
          title: l10n.analysis_chartTitle,
          icon: Icons.visibility_off_outlined,
          iconColor: AppColors.textBody,
          message: l10n.share_studyHidden(name),
        )
      else if (empty)
        _EmptyCard(
          placeholder: true,
          text: self ? l10n.analysis_emptySelf : l10n.analysis_emptyOther(name),
          action: self
              ? FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: () => _open(context, '/study/timer'),
                  child: Text(l10n.perf_startStudying),
                )
              : null,
        )
      else
        AnalysisChartCard(
          weeks: state.weeks,
          now: now,
          studyShared: study,
          testsShared: tests,
          studentName: name,
        ),
      if (tests)
        _subjects(context, l10n, empty: empty, self: self, name: name)
      else if (study)
        NotSharedCard(
          title: l10n.analysis_subjectsTitlePlain,
          icon: Icons.school_outlined,
          iconColor: AppColors.accentBlue,
          message: l10n.share_testsHidden(name),
        ),
      AnalysisReportRow(
        mode: mode,
        generating: state.isGenerating,
        onGenerate: () =>
            context.read<StudentReportCubit>().generateAndOpenReport(),
        onPlus: () => _open(
          context,
          '/membership/paywall',
          withStudent: false,
          reload: false,
        ),
      ),
    ];

    return RefreshIndicator(
      onRefresh: () => _reload(context),
      // Üç kart: tembel liste gerekmez; hepsi kurulur (ekran okuyucu ve testler
      // görünür alanın altındaki PDF satırını da bulur).
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < cards.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 16),
              cards[i],
            ],
          ],
        ),
      ),
    );
  }

  Widget _subjects(
    BuildContext context,
    AppLocalizations l10n, {
    required bool empty,
    required bool self,
    required String name,
  }) {
    final List<SubjectTrend> trends = subjectTrends(state.performance, now);
    if (!empty && trends.isNotEmpty) {
      return AnalysisSubjectsCard(
        trends: trends,
        now: now,
        onOpenTopics: (_) => _openTopics(context),
      );
    }
    return _EmptyCard(
      label: l10n.analysis_subjectsTitlePlain,
      text: empty
          ? (self
                ? l10n.analysis_emptyTestsSelf
                : l10n.analysis_emptyTestsOther(name))
          : l10n.analysis_noRecentTests,
      action: self
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.border),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => _open(context, '/study/test'),
              child: Text(l10n.perf_addTest),
            )
          : null,
    );
  }

  /// Ekranı açan öğrencinin kendisi mi (öğretmen/veli değil)?
  bool _isStudentViewer(BuildContext context) {
    try {
      final List<String> roles = context.select<AuthCubit, List<String>>(
        (AuthCubit c) => c.state.session?.roles ?? const <String>[],
      );
      return headerRoleOf(roles) == HeaderRole.student;
    } on ProviderNotFoundException {
      return false;
    }
  }

  /// Üyelik gerçekten yüklenmiş ve Premium değilse PDF satırı baştan "Plus'a geç"
  /// gösterir; bilinmiyorsa Oluştur denenir ve 402 gelirse aynı hale geçilir.
  bool _isKnownFree(BuildContext context) {
    try {
      return context.select<MembershipCubit, bool>(
        (MembershipCubit c) =>
            c.state.status == MembershipStatus.loaded &&
            !c.state.membership.isPremium,
      );
    } on ProviderNotFoundException {
      return false;
    }
  }
}

/// Veri yokken ya da son üç ayda test yokken gösterilen kart.
class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.text,
    this.label,
    this.placeholder = false,
    this.action,
  });

  final String text;
  final String? label;
  final bool placeholder;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: analysisCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (label != null) ...<Widget>[
            Text(
              label!,
              style: const TextStyle(
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (placeholder) ...<Widget>[
            ExcludeSemantics(
              child: Container(
                height: 96,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                decoration: BoxDecoration(
                  color: AppColors.tabBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List<Widget>.generate(
                    6,
                    (_) => Container(
                      width: 20,
                      height: 2,
                      color: AppColors.dashedBorder,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            text,
            style: const TextStyle(
              fontSize: 15,
              height: 21 / 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          if (action != null) ...<Widget>[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}
