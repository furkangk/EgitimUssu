import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/cubit/study_timer_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/cubit/study_timer_state.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_mode_tabs.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_prep_view.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_records_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_records_view.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_running_view.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_summary_view.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StudyTimerPage extends StatelessWidget {
  const StudyTimerPage({
    super.key,
    required this.studentId,
    this.initialSubject,
    this.initialTopic,
    this.initialLessonId,
  });

  final String studentId;

  /// "Devam Et" gibi akışlardan gelen ön-doldurulmuş ders/konu.
  final String? initialSubject;
  final String? initialTopic;

  /// Ç-06: "Bugünün planı"ndan / takvimden başlatıldığında bağlı plan (occurrence entryId).
  final String? initialLessonId;

  @override
  Widget build(BuildContext context) {
    // Sağlayıcının `create`'inde bağımlılık kurulamaz; metinler burada alınır.
    final AppLocalizations l10n = AppLocalizations.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider<StudyTimerCubit>(
          create: (_) => StudyTimerCubit.create()..restore(studentId),
        ),
        BlocProvider<TimerRecordsCubit>(
          create: (_) =>
              TimerRecordsCubit(injector<StudyRepository>(), l10n: l10n)
                ..load(studentId),
        ),
      ],
      child: _StudyTimerView(
        studentId: studentId,
        initialSubject: initialSubject,
        initialTopic: initialTopic,
        initialLessonId: initialLessonId,
      ),
    );
  }
}

class _StudyTimerView extends StatefulWidget {
  const _StudyTimerView({
    required this.studentId,
    this.initialSubject,
    this.initialTopic,
    this.initialLessonId,
  });

  final String studentId;
  final String? initialSubject;
  final String? initialTopic;
  final String? initialLessonId;

  @override
  State<_StudyTimerView> createState() => _StudyTimerViewState();
}

class _StudyTimerViewState extends State<_StudyTimerView> {
  /// K6 üst sekmeleri: Kronometre (hazırlık) · Kayıtlarım.
  TimerMode _mode = TimerMode.stopwatch;

  /// Kayıtlarım sekmesini açar — özetteki "Kayıtlarıma git" bunu çağırır.
  void onOpenRecords() => setState(() => _mode = TimerMode.records);

  /// Özet → "Kayıtlarıma git": özeti kapatır, Kayıtlarım sekmesini açar ve
  /// listeyi yeniden yükler (yeni kayıt görünsün).
  void _goToRecords() {
    context.read<StudyTimerCubit>().acknowledgeSummary();
    onOpenRecords();
    context.read<TimerRecordsCubit>().load(widget.studentId);
  }

  /// Onaylı iptal: başarılıysa kısa bir bildirim gösterir (hata dinleyicide).
  Future<void> _discard() async {
    final StudyTimerCubit cubit = context.read<StudyTimerCubit>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String message = AppLocalizations.of(context).krono_discarded;
    await cubit.discard();
    if (!mounted || cubit.state.hasActive) return;
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return RoleScaffold(
      semanticTitle: AppLocalizations.of(context).krono_title,
      body: BlocConsumer<StudyTimerCubit, StudyTimerState>(
        // Hata yalnız yeni geldiğinde bir kez gösterilir; sayaç her saniye
        // durum yaydığı için koşulsuz dinleyici bildirimi tekrarlardı.
        listenWhen: (previous, current) =>
            current.errorMessage != null &&
            current.errorMessage != previous.errorMessage,
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          final cubit = context.read<StudyTimerCubit>();
          // Seans bitince özet tüm gövdeyi kaplar (üst sekmeler gizli);
          // kullanıcı "Kayıtlarıma git" diyene kadar açık kalır.
          final completed = state.completedSummary;
          if (completed != null) {
            return TimerSummaryView(
              summary: completed,
              netSeconds: state.elapsedSeconds,
              breakSeconds: state.breakSeconds,
              breakCount: state.breakCount,
              targetMinutes: state.targetMinutes,
              onGoToRecords: _goToRecords,
            );
          }
          // Çalışırken / molada kadran tüm gövdedir (üst sekmeler gizli).
          if (state.hasActive) {
            return TimerRunningView(
              state: state,
              onPause: cubit.pause,
              onResume: cubit.resume,
              onFinish: cubit.complete,
              onDiscard: _discard,
            );
          }
          return Column(
            children: <Widget>[
              TimerModeTabs(
                mode: _mode,
                onChanged: (mode) => setState(() => _mode = mode),
              ),
              Expanded(
                child: IndexedStack(
                  index: _mode.index,
                  children: <Widget>[
                    TimerPrepView(
                      studentId: widget.studentId,
                      initialSubject: widget.initialSubject,
                      initialTopic: widget.initialTopic,
                      initialLessonId: widget.initialLessonId,
                    ),
                    TimerRecordsView(studentId: widget.studentId),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
