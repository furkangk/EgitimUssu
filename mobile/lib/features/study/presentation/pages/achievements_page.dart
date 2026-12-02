import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_spotlight.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_tile.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum _BadgeFilter { all, earned, locked }

/// Öğrenci rozetleri (R2): üstte seçili rozet paneli, altında Tümü /
/// Kazanılan / Yoldaki süzgeci ve 3 sütun vitrin. Giriş: Profil › rozetler.
class AchievementsPage extends StatefulWidget {
  const AchievementsPage({super.key, required this.studentId, this.clock});

  final String studentId;

  /// Testlerde sabit "şimdi"; uygulamada `DateTime.now`.
  @visibleForTesting
  final DateTime Function()? clock;

  @override
  State<AchievementsPage> createState() => _AchievementsPageState();
}

class _AchievementsPageState extends State<AchievementsPage> {
  late Future<List<StudyAchievement>> _future = _fetch();

  /// Son başarılı liste (yenileme sırasında ekran boşa düşmesin).
  List<StudyAchievement>? _last;
  String? _selectedCode;
  _BadgeFilter _filter = _BadgeFilter.all;

  Future<List<StudyAchievement>> _fetch() =>
      injector<StudyRepository>().getAchievements(widget.studentId);

  void _reload() {
    final Future<List<StudyAchievement>> next = _fetch();
    setState(() {
      _future = next;
    });
  }

  Future<void> _openAction(StudyAchievement a) async {
    final String route = badgeKindOf(a.category) == BadgeKind.tests
        ? '/study/test?studentId=${widget.studentId}'
        : '/study/timer?studentId=${widget.studentId}';
    await context.push(route);
    // Kronometre / deneme sonrası ilerleme ve yeni rozet görünsün.
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return RoleScaffold(
      semanticTitle: l10n.badge_title,
      body: FutureBuilder<List<StudyAchievement>>(
        future: _future,
        builder:
            (BuildContext context, AsyncSnapshot<List<StudyAchievement>> s) {
              // Geri dönüşteki yenileme sürerken ya da başarısız olursa son
              // başarılı liste gösterilmeye devam eder.
              final List<StudyAchievement>? last = _last;
              if (s.connectionState != ConnectionState.done) {
                return last == null
                    ? LoadingStateView(message: l10n.badge_loading)
                    : _content(context, l10n, last);
              }
              if (s.hasError) {
                if (last != null) return _content(context, l10n, last);
                return ErrorStateView(
                  message: l10n.badge_loadError,
                  retryLabel: l10n.badge_retry,
                  onRetry: _reload,
                );
              }
              final List<StudyAchievement> items =
                  s.data ?? const <StudyAchievement>[];
              _last = items;
              if (items.isEmpty) {
                return EmptyStateView(
                  title: l10n.badge_emptyAll,
                  subtitle: l10n.badge_emptyEarned,
                );
              }
              return _content(context, l10n, items);
            },
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l10n,
    List<StudyAchievement> items,
  ) {
    final DateTime now = (widget.clock ?? DateTime.now)();
    final StudyAchievement selected =
        items
            .where((StudyAchievement a) => a.code == _selectedCode)
            .firstOrNull ??
        defaultSpotlight(items)!;
    final int earned = items.where((StudyAchievement a) => a.earned).length;
    final List<StudyAchievement> shown = items
        .where(
          (StudyAchievement a) => switch (_filter) {
            _BadgeFilter.all => true,
            _BadgeFilter.earned => a.earned,
            _BadgeFilter.locked => !a.earned,
          },
        )
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: <Widget>[
        AchievementSpotlight(
          items: items,
          selected: selected,
          now: now,
          onAction: () => _openAction(selected),
        ),
        const SizedBox(height: 16),
        Semantics(
          label: l10n.badge_filterLabel,
          container: true,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.tabBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: <Widget>[
                for (final (_BadgeFilter f, String label)
                    in <(_BadgeFilter, String)>[
                      (_BadgeFilter.all, l10n.badge_filterAll(items.length)),
                      (_BadgeFilter.earned, l10n.badge_filterEarned(earned)),
                      (
                        _BadgeFilter.locked,
                        l10n.badge_filterLocked(items.length - earned),
                      ),
                    ])
                  Expanded(
                    child: _FilterButton(
                      key: Key('badge-filter-${f.name}'),
                      label: label,
                      selected: _filter == f,
                      onTap: () => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (shown.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              _filter == _BadgeFilter.earned
                  ? l10n.badge_emptyEarned
                  : l10n.badge_emptyLocked,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          for (int r = 0; r < shown.length; r += 3)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int c = 0; c < 3; c++) ...<Widget>[
                      if (c > 0) const SizedBox(width: 10),
                      Expanded(
                        child: r + c < shown.length
                            ? AchievementTile(
                                achievement: shown[r + c],
                                selected: shown[r + c].code == selected.code,
                                now: now,
                                onTap: () => setState(
                                  () => _selectedCode = shown[r + c].code,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? AppColors.surface : AppColors.textBody,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
