import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/cubit/study_home_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/cubit/study_home_state.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/home_shortcuts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/home_timeline_view.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/widgets/student_bottom_nav.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class StudentHomePage extends StatelessWidget {
  const StudentHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<StudyHomeCubit>(
      create: (_) => StudyHomeCubit.create()
        ..load(
          userId: context.read<AuthCubit>().state.session?.userId ?? '',
          fullName: context.read<AuthCubit>().state.session?.fullName ?? '',
        ),
      child: const _StudentHomeView(),
    );
  }
}

class _StudentHomeView extends StatelessWidget {
  const _StudentHomeView();

  void _reload(BuildContext context) {
    final session = context.read<AuthCubit>().state.session;
    context.read<StudyHomeCubit>().refresh(
      userId: session?.userId ?? '',
      fullName: session?.fullName ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.read<AuthCubit>().state.session;
    final firstName = (session?.fullName.trim().isNotEmpty ?? false)
        ? session!.fullName.trim().split(' ').first
        : null;
    final greeting = firstName != null
        ? AppLocalizations.of(context).study_hello3((firstName).toString())
        : AppLocalizations.of(context).study_hello2;

    return RoleScaffold(
      semanticTitle: greeting,
      body: SafeArea(
        top: false,
        bottom: false,
        child: BlocBuilder<StudyHomeCubit, StudyHomeState>(
          builder: (context, state) {
            if (state.status == StudyHomeStatus.loading ||
                state.status == StudyHomeStatus.initial) {
              return LoadingStateView(
                message: AppLocalizations.of(
                  context,
                ).study_loadingStudyDashboard,
              );
            }
            if (state.status == StudyHomeStatus.error) {
              return ErrorStateView(
                message:
                    state.errorMessage ??
                    AppLocalizations.of(context).study_anErrorOccurred,
                onRetry: () => _reload(context),
              );
            }
            final d = state.dashboard!;
            final studentId = state.studentId!;
            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async => _reload(context),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: <Widget>[
                  WeekCard(
                    dashboard: d,
                    weekly: state.weekly,
                    // Kronometreden dönünce hafta kartı yeni seansı göstersin.
                    onStart: () async {
                      await context.push('/study/timer?studentId=$studentId');
                      if (context.mounted) _reload(context);
                    },
                  ),
                  const SizedBox(height: 20),
                  HomeShortcuts(studentId: studentId),
                  const SizedBox(height: 20),
                  HomeTimelineView(studentId: studentId),
                ],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: const StudentBottomNav(current: StudentNavTab.work),
    );
  }
}
