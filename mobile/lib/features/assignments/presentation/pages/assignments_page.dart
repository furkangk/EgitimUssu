import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/cubit/assignments_list_cubit.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/cubit/assignments_list_state.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_bottom_nav.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_page_header.dart';
import 'package:egitim_ussu_mobile/shared/widgets/paged_list_boundary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

class AssignmentsPage extends StatefulWidget {
  const AssignmentsPage({super.key});

  @override
  State<AssignmentsPage> createState() => _AssignmentsPageState();
}

enum _AssignmentFilter {
  all,
  pending,
  inProgress,
  completed;

  String label(BuildContext context) => switch (this) {
    _AssignmentFilter.all => AppLocalizations.of(context).p19list_all,
    _AssignmentFilter.pending => AppLocalizations.of(context).p19list_pending,
    _AssignmentFilter.inProgress => AppLocalizations.of(
      context,
    ).p19list_inProgress,
    _AssignmentFilter.completed => AppLocalizations.of(
      context,
    ).p19list_completedGroup,
  };

  bool matches(String? status) {
    return switch (this) {
      _AssignmentFilter.all => true,
      _AssignmentFilter.pending => status == 'Pending',
      _AssignmentFilter.inProgress => status == 'InProgress',
      _AssignmentFilter.completed =>
        status == 'Completed' || status == 'Cancelled',
    };
  }
}

class _AssignmentsPageState extends State<AssignmentsPage> {
  _AssignmentFilter _filter = _AssignmentFilter.all;
  late AssignmentsListCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = AssignmentsListCubit.create();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = context.read<AuthCubit>().state.session?.userId;
    if (userId != null) {
      _cubit.load(userId);
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  /// M06-4: Ödev değerlendirme. Sunucu yalnız **onaylanmış** ödevi puanladığı için, ödev
  /// henüz onaylı değilse önce onay çağrısı yapılır — öğretmen için tek bir "değerlendir" adımı.
  Future<void> _openGradeSheet(AssignmentItem item) async {
    final result = await showModalBottomSheet<_GradeInput>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GradeSheet(item: item),
    );
    if (result == null || !mounted) return;

    final repository = injector<AssignmentRepository>();
    try {
      if (item.status != 'Approved') {
        await repository.approveAssignment(item.id!, result.feedback);
      }
      await repository.gradeAssignment(item.id!, result.score, result.feedback);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(
              context,
            ).p19list_scoreSaved(result.score.toString()),
          ),
          backgroundColor: AppColors.accentGreen,
        ),
      );
      final userId = context.read<AuthCubit>().state.session?.userId;
      if (userId != null) {
        await _cubit.refresh(userId);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.accentRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AssignmentsListCubit>.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: AppColors.background,
        bottomNavigationBar: AppBottomNav(current: AppNavTab.none),
        body: SafeArea(
          child: BlocBuilder<AssignmentsListCubit, AssignmentsListState>(
            builder: (context, state) {
              final filtered = state.assignments
                  .where((a) => _filter.matches(a.status))
                  .toList();

              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () {
                  final userId = context
                      .read<AuthCubit>()
                      .state
                      .session
                      ?.userId;
                  if (userId != null) {
                    return _cubit.refresh(userId);
                  }
                  return Future<void>.value();
                },
                child: PagedListBoundary(
                  hasMore: state.nextCursor != null,
                  isLoading: state.isLoadingMore,
                  errorMessage: state.assignments.isEmpty
                      ? null
                      : state.errorMessage,
                  onLoadMore: _cubit.loadMore,
                  builder: (controller) => ListView(
                    controller: controller,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 20),
                    children: <Widget>[
                      AppPageHeader(
                        title: AppLocalizations.of(context).p19list_assignments,
                      ),
                      SizedBox(height: 20),
                      _SummaryRow(assignments: state.assignments),
                      SizedBox(height: 18),
                      _FilterTabs(
                        selected: _filter,
                        onChanged: (f) => setState(() => _filter = f),
                      ),
                      SizedBox(height: 14),
                      if (state.isLoading)
                        _ShimmerList()
                      else if (state.errorMessage != null &&
                          state.assignments.isEmpty)
                        _ErrorCard(
                          message: state.errorMessage!,
                          onRetry: () {
                            final userId = context
                                .read<AuthCubit>()
                                .state
                                .session
                                ?.userId;
                            if (userId != null) {
                              _cubit.load(userId);
                            }
                          },
                        )
                      else if (filtered.isEmpty)
                        _EmptyCard(filter: _filter)
                      else
                        ...filtered.map(
                          (a) => Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: _AssignmentTile(
                              item: a,
                              onGrade: a.id == null
                                  ? null
                                  : () => _openGradeSheet(a),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.assignments});

  final List<AssignmentItem> assignments;

  @override
  Widget build(BuildContext context) {
    final pending = assignments.where((a) => a.status == 'Pending').length;
    final inProgress = assignments
        .where((a) => a.status == 'InProgress')
        .length;
    final completed = assignments.where((a) => a.status == 'Completed').length;

    return Container(
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            AppLocalizations.of(context).p19list_assignmentSummary,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 4),
          Text(
            AppLocalizations.of(context).p19list_assignmentSummaryHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.72),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _SummaryMetric(
                  label: AppLocalizations.of(context).p19list_pending,
                  value: '$pending',
                  icon: Icons.hourglass_empty_rounded,
                  color: AppColors.amber,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _SummaryMetric(
                  label: AppLocalizations.of(context).p19list_inProgress,
                  value: '$inProgress',
                  icon: Icons.autorenew_rounded,
                  color: AppColors.accentBlue,
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _SummaryMetric(
                  label: AppLocalizations.of(context).p19list_completedGroup,
                  value: '$completed',
                  icon: Icons.check_circle_outline_rounded,
                  color: AppColors.accentGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: 96),
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: color, size: 20),
          SizedBox(height: 10),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.78),
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  const _FilterTabs({required this.selected, required this.onChanged});

  final _AssignmentFilter selected;
  final ValueChanged<_AssignmentFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: _AssignmentFilter.values.map((f) {
          final isSelected = f == selected;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onChanged(f),
              child: AnimatedContainer(
                duration: Duration(milliseconds: 160),
                padding: EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    f.label(context),
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: isSelected
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _AssignmentTile extends StatelessWidget {
  const _AssignmentTile({required this.item, this.onGrade});

  final AssignmentItem item;

  /// M06-4: Değerlendirme sayfasını açar. `null` ise ödev henüz kaydedilmemiştir.
  final VoidCallback? onGrade;

  @override
  Widget build(BuildContext context) {
    final (color, icon, label) = _statusMeta(context, item.status);
    final dueText = _dueLabel(context, item.dueDateUtc);

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onGrade,
      child: Container(
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.soft,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (item.description.isNotEmpty) ...<Widget>[
                    SizedBox(height: 3),
                    Text(
                      item.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (dueText != null) ...<Widget>[
                    SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.event_rounded,
                          size: 13,
                          color: AppColors.textSecondary,
                        ),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            dueText,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (item.isGraded) ...<Widget>[
                  SizedBox(height: 6),
                  _ScoreBadge(score: item.score!),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  static (Color, IconData, String) _statusMeta(
    BuildContext context,
    String? status,
  ) {
    return switch (status) {
      'Pending' => (
        AppColors.amber,
        Icons.hourglass_empty_rounded,
        AppLocalizations.of(context).p19list_pending,
      ),
      'InProgress' => (
        AppColors.accentBlue,
        Icons.autorenew_rounded,
        AppLocalizations.of(context).p19list_inProgress,
      ),
      'Completed' => (
        AppColors.accentGreen,
        Icons.check_circle_outline_rounded,
        AppLocalizations.of(context).p19list_completed,
      ),
      'Cancelled' => (
        AppColors.accentRed,
        Icons.cancel_outlined,
        AppLocalizations.of(context).p19list_cancelled,
      ),
      'Approved' => (
        AppColors.accentGreen,
        Icons.verified_rounded,
        AppLocalizations.of(context).p19list_approved,
      ),
      'ReturnedForRevision' => (
        AppColors.amber,
        Icons.replay_rounded,
        AppLocalizations.of(context).p19list_revision,
      ),
      _ => (AppColors.purple, Icons.assignment_outlined, status ?? '-'),
    };
  }

  static String? _dueLabel(BuildContext context, DateTime? date) {
    if (date == null) return null;
    return DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).format(date.toLocal());
  }
}

class _ShimmerList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Color(0xFFEEF4FB),
      highlightColor: Colors.white,
      child: Column(
        children: List<Widget>.generate(
          5,
          (_) => Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Container(
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.filter});

  final _AssignmentFilter filter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.assignment_outlined,
            size: 40,
            color: AppColors.textSecondary.withValues(alpha: 0.5),
          ),
          SizedBox(height: 12),
          Text(
            filter == _AssignmentFilter.all
                ? AppLocalizations.of(context).p19list_noAssignments
                : AppLocalizations.of(
                    context,
                  ).p19list_filteredEmpty(filter.label(context)),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6),
          Text(
            AppLocalizations.of(context).p19list_giveAssignmentHint,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.error_outline_rounded,
            size: 36,
            color: AppColors.accentRed,
          ),
          SizedBox(height: 10),
          Text(
            AppLocalizations.of(context).p19list_assignmentsFailed,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          SizedBox(height: 14),
          TextButton(
            onPressed: onRetry,
            child: Text(AppLocalizations.of(context).p19list_retry),
          ),
        ],
      ),
    );
  }
}

/// M06-4: Ödev puan rozeti (0–100).
class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        AppLocalizations.of(context).p19list_scoreValue(score.toString()),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

/// Değerlendirme sayfasının çıktısı: puan + isteğe bağlı geri bildirim.
class _GradeInput {
  const _GradeInput({required this.score, this.feedback});

  final int score;
  final String? feedback;
}

/// M06-4: Öğretmenin puan (0–100) ve geri bildirim girdiği alt sayfa.
class _GradeSheet extends StatefulWidget {
  const _GradeSheet({required this.item});

  final AssignmentItem item;

  @override
  State<_GradeSheet> createState() => _GradeSheetState();
}

class _GradeSheetState extends State<_GradeSheet> {
  late double _score = (widget.item.score ?? 80).toDouble();
  late final TextEditingController _feedback = TextEditingController(
    text: widget.item.teacherFeedback ?? '',
  );

  @override
  void dispose() {
    _feedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            SizedBox(height: 16),
            Text(
              AppLocalizations.of(context).p19list_reviewAssignment,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
            SizedBox(height: 4),
            Text(
              widget.item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            SizedBox(height: 18),
            Row(
              children: <Widget>[
                Text(
                  AppLocalizations.of(context).p19list_score,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Spacer(),
                _ScoreBadge(score: _score.round()),
              ],
            ),
            Slider(
              value: _score,
              min: 0,
              max: 100,
              divisions: 100,
              label: '${_score.round()}',
              activeColor: AppColors.primary,
              onChanged: (value) => setState(() => _score = value),
            ),
            SizedBox(height: 8),
            TextField(
              controller: _feedback,
              maxLines: 3,
              maxLength: 2000,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(
                  context,
                ).p19list_feedbackOptional,
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(
                  _GradeInput(
                    score: _score.round(),
                    feedback: _feedback.text.trim().isEmpty
                        ? null
                        : _feedback.text.trim(),
                  ),
                ),
                child: Text(AppLocalizations.of(context).p19list_saveScore),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
