import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/sharing/study_sharing_card.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/goals/goal_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/goals/goal_editor_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/study_format.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/premium_lock.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// H1 Hedefler sayfası: günlük / haftalık / deneme neti hedef kartları (kalemle
/// yerinde düzenlenir, aynı anda tek kart açık) ve "Kimler görebilir?" paylaşım
/// kartı. `/study/goals` de buraya yönlenir.
class StudentGoalsOverviewPage extends StatelessWidget {
  const StudentGoalsOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final String? userId = context.select(
      (AuthCubit c) => c.state.session?.userId,
    );
    return RoleScaffold(
      semanticTitle: l.study_goals,
      body: userId == null
          ? Center(child: Text(l.auth_loginTitle))
          : BlocProvider<SettingsCubit>(
              key: ValueKey<String>(userId),
              create: (_) => SettingsCubit.create()
                ..setLocalizations(l)
                ..load(userId),
              child: const _GoalsView(),
            ),
    );
  }
}

enum _Kind { daily, weekly, net }

class _GoalsView extends StatefulWidget {
  const _GoalsView();

  @override
  State<_GoalsView> createState() => _GoalsViewState();
}

class _GoalsViewState extends State<_GoalsView> {
  StudyRepository get _repo => injector<StudyRepository>();

  String? _studentId;
  StudyDashboard? _dashboard;

  /// Kayıtlı hedef: panodan gelir, her başarılı kayıtta sunucu yanıtıyla
  /// değişir. Kaydet, düzenlenmeyen alanları buradan **aynen** gönderir
  /// (ücretsiz üyede kayıtlı net hedefi 402'ye takılmaz).
  StudyGoal? _goal;
  SharingPeople _people = SharingPeople.empty;
  bool _loading = true;
  String? _error;

  /// Açık düzenleyici (aynı anda en çok bir kart) ve taslağı.
  _Kind? _editing;
  int _draft = 0;
  bool _draftOn = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    String? failure;
    try {
      final session = context.read<AuthCubit>().state.session;
      final String studentId =
          _studentId ??
          await StudentScope.resolve(
            userId: session?.userId ?? '',
            fullName: session?.fullName ?? '',
          );
      final StudyDashboard dashboard = await _repo.getDashboard(studentId);
      if (!mounted) return;
      setState(() {
        _studentId = studentId;
        _dashboard = dashboard;
        _goal = dashboard.activeGoal;
        _loading = false;
        _error = null;
      });
      unawaited(_loadPeople(studentId));
      return;
    } on ApiException catch (e) {
      failure = e.message;
    } catch (_) {
      // API dışı hata: genel yükleme metni gösterilir (aşağıda).
    }
    if (!mounted) return;
    final String message =
        failure ?? AppLocalizations.of(context).goals_loadFailed;
    if (silent && _dashboard != null) {
      _snack(message, error: true);
      return;
    }
    setState(() {
      _error = message;
      _loading = false;
    });
  }

  /// Paylaşım kartındaki veli/öğretmen adları. Uçlar öğrenci **profil**
  /// kimliği ister (oturum kullanıcı kimliği değil).
  Future<void> _loadPeople(String studentId) async {
    final SharingPeople people = await loadSharingPeople(studentId);
    if (mounted) setState(() => _people = people);
  }

  Future<void> _refresh() async {
    final SettingsCubit settings = context.read<SettingsCubit>();
    await Future.wait(<Future<void>>[_load(silent: true), settings.refresh()]);
  }

  // ---- Düzenleme ----------------------------------------------------------

  GoalBounds _bounds(_Kind kind) => switch (kind) {
    _Kind.daily => GoalLimits.daily,
    _Kind.weekly => GoalLimits.weekly,
    _Kind.net => GoalLimits.net,
  };

  void _open(_Kind kind) {
    if (_saving) return;
    final StudyGoal? goal = _goal;
    setState(() {
      _editing = kind;
      switch (kind) {
        case _Kind.daily:
          final int daily = goal?.dailyGoalMinutes ?? 0;
          _draftOn = true;
          _draft = daily > 0
              ? clampGoal(daily, GoalLimits.daily)
              : GoalLimits.dailyDefault;
        case _Kind.weekly:
          final int weekly = goal?.weeklyGoalMinutes ?? 0;
          _draftOn = weekly > 0;
          _draft = weekly > 0
              ? clampGoal(weekly, GoalLimits.weekly)
              : GoalLimits.weeklyDefault;
        case _Kind.net:
          final double net = goal?.targetNet ?? 0;
          _draftOn = net > 0;
          _draft = net > 0
              ? clampGoal(net.round(), GoalLimits.net)
              : GoalLimits.netDefault;
      }
    });
  }

  void _cancel() {
    if (_saving) return;
    setState(() => _editing = null);
  }

  VoidCallback? _stepper(int direction) {
    final _Kind? kind = _editing;
    if (kind == null || _saving) return null;
    final GoalBounds bounds = _bounds(kind);
    final int next = stepGoal(_draft, direction * bounds.step, bounds);
    if (next == _draft) return null;
    return () => setState(() => _draft = next);
  }

  Future<void> _save() async {
    final _Kind? kind = _editing;
    final String? studentId = _studentId;
    if (kind == null || studentId == null || _saving) return;
    final AppLocalizations l = AppLocalizations.of(context);
    final StudyGoal? goal = _goal;
    final double? storedNet = goal?.targetNet;
    int daily = goal?.dailyGoalMinutes ?? 0;
    int? weekly = goal?.weeklyGoalMinutes;
    double? net = storedNet;
    final String message;
    switch (kind) {
      case _Kind.daily:
        daily = _draft;
        message = l.goals_savedDaily;
      case _Kind.weekly:
        weekly = _draftOn ? _draft : null;
        message = _draftOn ? l.goals_savedWeekly : l.goals_removedWeekly;
      case _Kind.net:
        // Değiştirilmeyen ondalıklı kayıtlı hedef, yuvarlanmadan geri gider.
        net = !_draftOn
            ? null
            : (storedNet != null && storedNet.round() == _draft)
            ? storedNet
            : _draft.toDouble();
        message = _draftOn ? l.goals_savedNet : l.goals_removedNet;
    }
    setState(() => _saving = true);
    String? failure;
    try {
      final StudyGoal saved = await _repo.updateGoals(
        studentId,
        dailyGoalMinutes: daily,
        weeklyGoalMinutes: weekly,
        targetNet: net,
        subject: goal?.subject,
      );
      if (!mounted) return;
      setState(() {
        _goal = saved;
        _editing = null;
        _saving = false;
      });
      _snack(message);
      return;
    } on ApiException catch (e) {
      failure = e.message;
    } catch (_) {
      failure = l.goals_saveFailed;
    }
    if (!mounted) return;
    // Taslak ve açık düzenleyici korunur; kullanıcı tekrar kaydedebilir.
    setState(() => _saving = false);
    _snack(failure, error: true);
  }

  /// Koyu bildirim (başarı) ya da kırmızı (hata); aynı anda tek bildirim.
  void _snack(String message, {bool error = false}) {
    // Paylaşım kartı bildirimi kayıt beklendikten sonra çağırır; sayfa
    // kapanmış olabilir.
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 20 / 14,
              fontWeight: FontWeight.w600,
              color: AppColors.surface,
            ),
          ),
          backgroundColor: error ? AppColors.error : AppColors.textPrimary,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  // ---- Görünüm ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    if (_loading) {
      return LoadingStateView(message: l.study_loadingYourGoals);
    }
    if (_error != null || _dashboard == null) {
      return ErrorStateView(
        message: _error ?? l.goals_loadFailed,
        retryLabel: l.goals_retry,
        onRetry: _load,
      );
    }
    final bool premium = context.select(
      (MembershipCubit c) => c.state.isPremium,
    );
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _refresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: <Widget>[
          _dailyCard(l),
          const SizedBox(height: 12),
          _weeklyCard(l),
          const SizedBox(height: 12),
          premium ? _netCard(l) : _lockedNetCard(l),
          const SizedBox(height: 12),
          _sharing(l),
        ],
      ),
    );
  }

  String _min(AppLocalizations l, int minutes) => homeDuration(l, minutes);

  Widget _dailyCard(AppLocalizations l) {
    final int daily = _goal?.dailyGoalMinutes ?? 0;
    final int today = _dashboard!.todayEffectiveMinutes;
    final bool editing = _editing == _Kind.daily;
    final int threshold = _goal?.streakThresholdPercent ?? 60;
    return GoalCard(
      icon: Icons.timer_outlined,
      tone: GoalTone.daily,
      title: l.study_dailyGoal,
      value: daily > 0 ? _min(l, daily) : l.goals_none,
      valueMuted: daily <= 0,
      editKey: const ValueKey<String>('goal-edit-daily'),
      editLabel: l.goals_editDaily,
      onEdit: editing ? null : () => _open(_Kind.daily),
      children: <Widget>[
        if (!editing)
          daily > 0
              ? GoalProgress(
                  fraction: goalFraction(today, daily),
                  caption: today >= daily
                      ? l.goals_todayDone
                      : l.goals_todayLeft(_min(l, daily - today)),
                  ratio: l.goals_ratio(_min(l, today), _min(l, daily)),
                  tone: GoalTone.daily,
                  semanticLabel: l.goals_progressToday,
                )
              : GoalNote(l.goals_dailyEmpty(_min(l, today))),
        if (editing)
          _editor(l, <Widget>[
            _stepperRow(
              label: l.goals_perDay,
              value: _min(l, _draft),
              widest: _min(l, GoalLimits.daily.max - GoalLimits.daily.step),
              decrease: l.goals_decreaseMinutes(GoalLimits.daily.step),
              increase: l.goals_increaseMinutes(GoalLimits.daily.step),
            ),
            GoalHint(
              l.goals_dailyHint(_min(l, streakMinutes(_draft, threshold))),
            ),
          ]),
      ],
    );
  }

  Widget _weeklyCard(AppLocalizations l) {
    final int weekly = _goal?.weeklyGoalMinutes ?? 0;
    final int daily = _goal?.dailyGoalMinutes ?? 0;
    final int week = _dashboard!.weekEffectiveMinutes;
    final bool editing = _editing == _Kind.weekly;
    return GoalCard(
      icon: Icons.calendar_month_outlined,
      tone: GoalTone.weekly,
      title: l.study_weeklyGoal,
      value: weekly > 0 ? _min(l, weekly) : l.goals_none,
      valueMuted: weekly <= 0,
      editKey: const ValueKey<String>('goal-edit-weekly'),
      editLabel: l.goals_editWeekly,
      onEdit: editing ? null : () => _open(_Kind.weekly),
      children: <Widget>[
        if (!editing)
          weekly > 0
              ? GoalProgress(
                  fraction: goalFraction(week, weekly),
                  caption: week >= weekly
                      ? l.goals_weekDone
                      : l.goals_weekLeft(_min(l, weekly - week)),
                  ratio: l.goals_ratio(_min(l, week), _min(l, weekly)),
                  tone: GoalTone.weekly,
                  semanticLabel: l.goals_progressWeek,
                )
              : GoalNote(l.goals_weeklyEmpty(_min(l, week))),
        if (editing)
          _editor(l, <Widget>[
            GoalSwitchRow(
              label: l.goals_weeklyOn,
              on: _draftOn,
              enabled: !_saving,
              onTap: () => setState(() => _draftOn = !_draftOn),
            ),
            if (_draftOn) ...<Widget>[
              _stepperRow(
                label: l.goals_perWeek,
                value: _min(l, _draft),
                widest: _min(l, GoalLimits.weekly.max - GoalLimits.weekly.step),
                decrease: l.goals_decreaseMinutes(GoalLimits.weekly.step),
                increase: l.goals_increaseMinutes(GoalLimits.weekly.step),
              ),
              if (daily > 0) GoalHint(l.goals_weeklyHint(_min(l, daily * 7))),
            ],
          ]),
      ],
    );
  }

  Widget _netCard(AppLocalizations l) {
    final double target = _goal?.targetNet ?? 0;
    final double? last = _dashboard!.lastTest?.net;
    final bool editing = _editing == _Kind.net;
    final Widget? body;
    if (editing) {
      body = null;
    } else if (target <= 0) {
      body = GoalNote(
        last != null
            ? l.goals_netEmpty(StudyFormat.net(last))
            : l.goals_netEmptyNoTest,
      );
    } else if (last == null) {
      body = GoalNote(l.goals_netNoTest);
    } else {
      final double left = target - last;
      body = GoalProgress(
        fraction: goalFraction(last, target),
        caption: left <= 0
            ? l.goals_netDone
            : l.goals_netLeft(StudyFormat.net(last), StudyFormat.net(left)),
        ratio: l.goals_netRatio(StudyFormat.net(last), StudyFormat.net(target)),
        tone: GoalTone.net,
        semanticLabel: l.goals_progressNet,
      );
    }
    return GoalCard(
      icon: Icons.track_changes_rounded,
      tone: GoalTone.net,
      title: l.goals_netTitle,
      value: target > 0 ? l.study_net(StudyFormat.net(target)) : l.goals_none,
      valueMuted: target <= 0,
      editKey: const ValueKey<String>('goal-edit-net'),
      editLabel: l.goals_editNet,
      onEdit: editing ? null : () => _open(_Kind.net),
      children: <Widget>[
        if (body != null) body,
        if (editing)
          _editor(l, <Widget>[
            GoalSwitchRow(
              label: l.goals_netOn,
              on: _draftOn,
              enabled: !_saving,
              onTap: () => setState(() => _draftOn = !_draftOn),
            ),
            if (_draftOn)
              _stepperRow(
                label: l.goals_netTarget,
                value: l.study_net('$_draft'),
                widest: l.study_net('${GoalLimits.net.max}'),
                decrease: l.goals_decreaseNet,
                increase: l.goals_increaseNet,
              ),
          ]),
      ],
    );
  }

  /// Ücretsiz üye: kilit hapı + açıklama + "Premium'a geç" (sunucu 402'si korunur).
  Widget _lockedNetCard(AppLocalizations l) {
    final double? last = _dashboard!.lastTest?.net;
    return GoalCard(
      icon: Icons.track_changes_rounded,
      tone: GoalTone.net,
      title: l.goals_netTitle,
      badge: GoalPremiumPill(label: l.goals_premium),
      children: <Widget>[
        GoalNote(
          last != null
              ? l.goals_lockedText(StudyFormat.net(last))
              : l.goals_lockedTextNoTest,
          color: AppColors.textBody,
        ),
        GoalUpgradeButton(
          label: l.goals_upgrade,
          onPressed: () => context.push(kPaywallRoute),
        ),
      ],
    );
  }

  Widget _editor(AppLocalizations l, List<Widget> children) => GoalEditor(
    cancelLabel: l.goals_cancel,
    saveLabel: l.goals_save,
    busy: _saving,
    onCancel: _cancel,
    onSave: _save,
    children: children,
  );

  Widget _stepperRow({
    required String label,
    required String value,
    required String widest,
    required String decrease,
    required String increase,
  }) => GoalStepper(
    label: label,
    valueText: value,
    widestValueText: widest,
    decreaseLabel: decrease,
    increaseLabel: increase,
    onDecrease: _stepper(-1),
    onIncrease: _stepper(1),
  );

  Widget _sharing(AppLocalizations l) {
    return BlocConsumer<SettingsCubit, SettingsState>(
      listenWhen: (previous, current) =>
          current.errorMessage != null &&
          current.errorMessage != previous.errorMessage &&
          current.settings != null,
      listener: (context, state) => _snack(state.errorMessage!, error: true),
      builder: (context, state) {
        final SettingsCubit cubit = context.read<SettingsCubit>()
          ..setLocalizations(l);
        final settings = state.settings;
        if (settings == null) {
          if (state.status == SettingsStatus.failure) {
            return ErrorStateView(
              message: state.errorMessage ?? l.p21privacy_loadFailed,
              retryLabel: l.goals_retry,
              onRetry: cubit.refresh,
            );
          }
          return LoadingStateView(message: l.p21privacy_loading);
        }
        return StudySharingCard(
          value: settings.sharing,
          busy: state.isSaving,
          people: _people,
          onChanged: cubit.setStudySharing,
          onToast: _snack,
          // Rıza sayfasının "…ya da Gizlilik ayarlarından kapatabilirsin"
          // konumu kartın varsayılanıdır.
          hint: l.goals_sharingHint,
        );
      },
    );
  }
}
