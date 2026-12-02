import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_logic.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_teachers.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_widgets.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/student_scope.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Liste → detay geçişinde taşınan veri (detay hemen çizilir; derin bağlantıda yoktur).
class StudentAssignmentArgs {
  const StudentAssignmentArgs({
    required this.item,
    required this.studentId,
    this.teachers = const <String, AssignmentTeacher>{},
  });

  final AssignmentItem item;
  final String studentId;
  final Map<String, AssignmentTeacher> teachers;
}

/// ÖD2 (2026-11-29): Öğrencinin ödevleri son güne göre gruplu (Gecikti / Bu hafta / Sonra /
/// Tarihsiz / Öğretmende) ve katlanır "Biten ödevler". Satır tam sayfa ödev detayını açar.
/// Sunucu sahiplik filtresini zorlar; gruplar istemcide, yüklenen tüm ödevler üzerinde.
class StudentAssignmentsPage extends StatefulWidget {
  const StudentAssignmentsPage({
    super.key,
    this.studentId,
    this.repository,
    this.messaging,
    this.teacherRepository,
    this.clock,
  });

  /// Testler ve çağıranlar için; yoksa oturumdan çözülür.
  final String? studentId;
  final AssignmentRepository? repository;
  final MessagingRepository? messaging;
  final TeacherRepository? teacherRepository;
  final DateTime Function()? clock;

  @override
  State<StudentAssignmentsPage> createState() => _StudentAssignmentsPageState();
}

class _StudentAssignmentsPageState extends State<StudentAssignmentsPage> {
  late final AssignmentRepository _repo =
      widget.repository ?? injector<AssignmentRepository>();

  bool _loading = true;
  String? _error;
  String? _studentId;
  List<AssignmentItem> _items = const <AssignmentItem>[];
  Map<String, AssignmentTeacher> _teachers =
      const <String, AssignmentTeacher>{};
  bool _showDone = false;
  int _generation = 0;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<String> _resolveStudentId() async {
    if (_studentId != null) return _studentId!;
    if (widget.studentId != null && widget.studentId!.isNotEmpty) {
      return widget.studentId!;
    }
    final session = context.read<AuthCubit>().state.session;
    return StudentScope.resolve(
      userId: session?.userId ?? '',
      fullName: session?.fullName ?? '',
    );
  }

  Future<void> _load({bool quiet = false}) async {
    final generation = ++_generation;
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final studentId = await _resolveStudentId();
      final items = await _repo.listByStudent(studentId);
      final teachers = await loadAssignmentTeachers(
        studentId: studentId,
        teacherUserIds: items.map((x) => x.teacherUserId ?? ''),
        messaging: widget.messaging ?? injector<MessagingRepository>(),
        teachers: widget.teacherRepository ?? injector<TeacherRepository>(),
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _studentId = studentId;
        _items = items;
        _teachers = teachers;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        if (!quiet || _items.isEmpty) _error = e.message;
      });
    }
  }

  Future<void> _open(AssignmentItem item) async {
    final id = item.id;
    final studentId = _studentId;
    if (id == null || studentId == null) return;
    await context.push(
      '/student/assignments/$id',
      extra: StudentAssignmentArgs(
        item: item,
        studentId: studentId,
        teachers: _teachers,
      ),
    );
    if (mounted) await _load(quiet: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RoleScaffold(
      semanticTitle: l.myAssignments_title,
      body: _loading
          ? LoadingStateView(message: l.myAssignments_loading)
          : _error != null
          ? ErrorStateView(message: _error!, onRetry: _load)
          : RefreshIndicator(onRefresh: _load, child: _list(l)),
    );
  }

  Widget _list(AppLocalizations l) {
    final now = _now;
    final sections = groupAssignments(_items, now);
    final children = <Widget>[];
    if (sections.isEmpty) {
      children.add(_EmptyCard(l: l));
    }
    for (final entry in sections.groups) {
      children
        ..add(
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Semantics(
              header: true,
              child: Text(
                groupLabel(entry.key, l),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: entry.key == AssignmentGroup.overdue
                      ? AppColors.error
                      : AppColors.textBody,
                ),
              ),
            ),
          ),
        )
        ..add(
          AssignmentBox(child: Column(children: _rows(entry.value, now, l))),
        )
        ..add(const SizedBox(height: 14));
    }
    if (sections.done.isNotEmpty) {
      children.add(
        AssignmentBox(
          child: Column(
            children: <Widget>[
              Semantics(
                button: true,
                expanded: _showDone,
                child: InkWell(
                  onTap: () => setState(() => _showDone = !_showDone),
                  child: SizedBox(
                    height: 56,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l.myAssignments_done,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          _CountPill(count: sections.done.length),
                          const SizedBox(width: 8),
                          AnimatedRotation(
                            turns: _showDone ? 0.5 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: const Icon(
                              Icons.expand_more_rounded,
                              color: AppColors.navInactive,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_showDone) ...<Widget>[
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.navBorder,
                ),
                ..._rows(sections.done, now, l, muted: true),
              ],
            ],
          ),
        ),
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: children,
    );
  }

  List<Widget> _rows(
    List<AssignmentItem> items,
    DateTime now,
    AppLocalizations l, {
    bool muted = false,
  }) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) {
        rows.add(
          const Divider(height: 1, thickness: 1, color: AppColors.navBorder),
        );
      }
      final item = items[i];
      rows.add(
        AssignmentRow(
          key: ValueKey<String>('assignment-row-${item.id}'),
          item: item,
          teacherLine: teacherLineOf(item, _teachers, l),
          now: now,
          muted: muted,
          onTap: () => _open(item),
        ),
      );
    }
    return rows;
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.divider,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AppColors.textBody,
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    return AssignmentBox(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.assignment_turned_in_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.myAssignments_emptyTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l.myAssignments_emptyBody,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppColors.textBody,
            ),
          ),
        ],
      ),
    );
  }
}
