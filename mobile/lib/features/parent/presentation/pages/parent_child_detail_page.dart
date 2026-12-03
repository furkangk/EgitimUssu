import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/widgets/teacher_conversation_picker.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/child_detail/child_detail_view.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_state.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_logic.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/cubit/student_report_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/session_required_view.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Veli Çocuk detayı (`/parent/child-detail`, `extra` = studentId).
///
/// ÇD1 · Gelişim (2026-12-03): yalnız gelişim (çalışma, derslere göre başarı,
/// denemeler). Dersler / Ödevler / Ödemeler kendi sekmelerine aynı çocuk
/// seçili gider. Yetki **onaylı veli bağı**yla, gizlilik öğrencinin paylaşım
/// ayarıyla sunucuda uygulanır.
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
              return _DetailBody(
                dashboard: dashboard,
                studentId: studentId,
                children: state.approvedChildren,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.dashboard,
    required this.studentId,
    required this.children,
  });

  final ChildDashboard dashboard;
  final String studentId;
  final List<ChildLink> children;

  /// İki tür de paylaşılmıyorsa rapor hiç istenmez.
  bool get _needsReport => dashboard.study.isShared || dashboard.tests.isShared;

  void _load(StudentReportCubit cubit) =>
      cubit.load(studentId, from: analysisFrom(DateTime.now()));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final index = children.indexWhere((c) => c.studentId == studentId);
    final link = index < 0 ? null : children[index];
    final linkName = link?.childDisplayName?.trim();
    final name = (linkName != null && linkName.isNotEmpty)
        ? linkName
        : (dashboard.childDisplayName ?? l10n.finance_ogrenci);
    final child = Uri.encodeQueryComponent(studentId);

    return BlocProvider<StudentReportCubit>(
      create: (_) {
        final cubit = StudentReportCubit.create();
        if (_needsReport) _load(cubit);
        return cubit;
      },
      child: BlocBuilder<StudentReportCubit, StudentReportState>(
        builder: (context, report) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: <Widget>[
            ParentChildDetailView(
              dashboard: dashboard,
              childName: name,
              colorIndex: index < 0 ? 0 : index,
              report: _needsReport
                  ? report
                  : const StudentReportState(status: ReportingStatus.loaded),
              onRetryReport: () => _load(context.read<StudentReportCubit>()),
              onLessons: () => context.push('/parent/lessons?child=$child'),
              onAssignments: () =>
                  context.push('/parent/assignments?child=$child'),
              onPayments: () => context.push('/parent/payments?child=$child'),
              messageButton: TeacherConversationPicker(
                studentId: studentId,
                compact: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
