import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/cubit/assignment_follow_up_cubit.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/cubit/assignment_follow_up_state.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_session_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_primary_button.dart';
import 'package:egitim_ussu_mobile/shared/widgets/form_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class AssignmentFormContext {
  const AssignmentFormContext({
    required this.studentName,
    required this.lessonName,
    this.lockSelection = false,
  });

  final String studentName;
  final String lessonName;
  final bool lockSelection;
}

class AssignmentFollowUpPage extends StatefulWidget {
  const AssignmentFollowUpPage({
    super.key,
    required this.lessonSessionId,
    this.initialContext,
  });

  final String lessonSessionId;
  final AssignmentFormContext? initialContext;

  @override
  State<AssignmentFollowUpPage> createState() => _AssignmentFollowUpPageState();
}

class _AssignmentEntry {
  _AssignmentEntry()
    : titleController = TextEditingController(),
      descriptionController = TextEditingController(),
      dueDateController = TextEditingController();

  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final TextEditingController dueDateController;
  DateTime? selectedDueDate;

  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    dueDateController.dispose();
  }
}

class _AssignmentFollowUpPageState extends State<AssignmentFollowUpPage> {
  final _formKey = GlobalKey<FormState>();
  final List<_AssignmentEntry> _assignments = [];
  List<LessonSession> _sessions = [];
  Map<String, String> _names = {};
  String? _sessionId;
  FollowUpAssignment? _existing;
  bool _loading = true;
  bool _failed = false;
  int _request = 0;
  bool _saved = false;

  bool get _canSave =>
      !_loading &&
      !_failed &&
      !_saved &&
      _existing != null &&
      _existing!.assignments.isEmpty;

  Future<void> _loadOptions() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final teacherId = context.read<AuthCubit>().state.session?.userId;
      if (teacherId == null) throw StateError('No teacher');
      final results = await Future.wait<Object>([
        injector<LessonSessionRepository>().listTeacherSessions(teacherId),
        injector<StudentRepository>().listByTeacher(teacherId),
      ]);
      if (!mounted) return;
      final sessions = (results[0] as List<LessonSession>)
          .where(
            (s) =>
                s.teacherUserId == teacherId &&
                s.status == 'Completed' &&
                s.id.isNotEmpty,
          )
          .toList();
      final selected = widget.lessonSessionId.isEmpty
          ? sessions.firstOrNull
          : sessions.where((s) => s.id == widget.lessonSessionId).firstOrNull;
      setState(() {
        _sessions = sessions;
        _names = {
          for (final student in results[1] as List<StudentProfile>)
            student.id: student.fullName,
        };
        _sessionId = selected?.id;
        _loading = false;
      });
      if (selected != null) await _selectSession(selected.id);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _selectSession(String id) async {
    final request = ++_request;
    setState(() {
      _sessionId = id;
      _existing = null;
      _loading = true;
      _failed = false;
      _saved = false;
    });
    try {
      final existing = await injector<AssignmentRepository>().getFollowUp(id);
      if (!mounted || request != _request) return;
      setState(() {
        _existing = existing;
        _loading = false;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _assignments.add(_AssignmentEntry());
    _loadOptions();
  }

  @override
  void dispose() {
    for (final entry in _assignments) {
      entry.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AssignmentFollowUpCubit>(
      create: (_) => AssignmentFollowUpCubit.create(),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: BlocConsumer<AssignmentFollowUpCubit, AssignmentFollowUpState>(
            listener: (context, state) {
              if (state.successMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppLocalizations.of(context).audit_assignmentSaved,
                    ),
                    backgroundColor: AppColors.accentGreen,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                setState(() => _saved = true);
                if (context.canPop()) context.pop();
              }
              if (state.errorMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.errorMessage!),
                    backgroundColor: AppColors.accentRed,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            builder: (context, state) {
              return Column(
                children: <Widget>[
                  _TopBar(
                    onBack: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/dashboard');
                      }
                    },
                  ),
                  Expanded(
                    child: Form(
                      key: _formKey,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                        children: <Widget>[
                          if (_loading) const LinearProgressIndicator(),
                          if (_failed) ...[
                            Text(AppLocalizations.of(context).audit_loadError),
                            TextButton(
                              onPressed: _loadOptions,
                              child: Text(
                                AppLocalizations.of(context).audit_retry,
                              ),
                            ),
                          ],
                          if (!_loading && _sessions.isEmpty)
                            Text(AppLocalizations.of(context).audit_noSessions),
                          if (_sessions.isNotEmpty)
                            DropdownButtonFormField<String>(
                              key: ValueKey(_sessionId),
                              initialValue: _sessionId,
                              isExpanded: true,
                              isDense: false,
                              itemHeight: null,
                              decoration: InputDecoration(
                                labelText: AppLocalizations.of(
                                  context,
                                ).audit_selectSession,
                              ),
                              items: _sessions
                                  .map(
                                    (session) => DropdownMenuItem(
                                      value: session.id,
                                      child: Text(_sessionLabel(session)),
                                    ),
                                  )
                                  .toList(),
                              onChanged:
                                  _loading ||
                                      state.isSaving ||
                                      (widget.initialContext?.lockSelection ==
                                              true &&
                                          widget.lessonSessionId.isNotEmpty)
                                  ? null
                                  : (id) {
                                      if (id != null) _selectSession(id);
                                    },
                              validator: (id) => id == null
                                  ? AppLocalizations.of(
                                      context,
                                    ).audit_selectSession
                                  : null,
                            ),
                          if (_existing?.assignments.isNotEmpty == true)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Text(
                                AppLocalizations.of(
                                  context,
                                ).audit_existingAssignments,
                              ),
                            ),
                          if (_saved)
                            Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: Text(
                                AppLocalizations.of(
                                  context,
                                ).audit_assignmentSaved,
                              ),
                            ),
                          if (_existing?.assignments.isNotEmpty == true)
                            ..._existing!.assignments.map(
                              (assignment) => Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        assignment.title,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleSmall,
                                      ),
                                      if (assignment.description.isNotEmpty)
                                        Text(assignment.description),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          if (_existing?.assignments.isNotEmpty != true &&
                              !_saved) ...[
                            const SizedBox(height: 16),
                            _SectionHeader(
                              icon: Icons.assignment_rounded,
                              title: AppLocalizations.of(
                                context,
                              ).audit_assignments,
                              trailing: Text(
                                '${_assignments.length}',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...List<Widget>.generate(_assignments.length, (i) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: _AssignmentEntryCard(
                                  index: i,
                                  entry: _assignments[i],
                                  canRemove: _assignments.length > 1,
                                  onRemove: () => _removeAssignment(i),
                                  onPickDate: () => _pickDueDate(i),
                                ),
                              );
                            }),
                            _AddAssignmentButton(onTap: _addAssignment),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            AppLocalizations.of(context).audit_resourcesHint,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        bottomNavigationBar:
            BlocBuilder<AssignmentFollowUpCubit, AssignmentFollowUpState>(
              builder: (context, state) {
                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: AppColors.divider)),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    MediaQuery.of(context).padding.bottom + 12,
                  ),
                  child: AppPrimaryButton(
                    label: AppLocalizations.of(context).common_save,
                    isLoading: state.isSaving,
                    onPressed: _canSave && !state.isSaving
                        ? () => _save(context)
                        : null,
                  ),
                );
              },
            ),
      ),
    );
  }

  void _addAssignment() {
    setState(() => _assignments.add(_AssignmentEntry()));
  }

  void _removeAssignment(int index) {
    setState(() {
      _assignments[index].dispose();
      _assignments.removeAt(index);
    });
  }

  Future<void> _pickDueDate(int index) async {
    final now = DateTime.now();
    final entry = _assignments[index];
    final picked = await showDatePicker(
      context: context,
      initialDate: entry.selectedDueDate ?? now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null || !mounted) return;
    setState(() {
      entry.selectedDueDate = picked;
      entry.dueDateController.text = _formatDate(picked);
    });
  }

  void _save(BuildContext context) {
    if (!_canSave || !(_formKey.currentState?.validate() ?? false)) return;

    final hasValidAssignment = _assignments.any(
      (e) => e.titleController.text.trim().isNotEmpty,
    );
    if (!hasValidAssignment) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).audit_assignmentRequired),
          backgroundColor: AppColors.accentRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final assignmentItems = _assignments
        .where((e) => e.titleController.text.trim().isNotEmpty)
        .map(
          (e) => AssignmentItem(
            title: e.titleController.text.trim(),
            description: e.descriptionController.text.trim(),
            dueDateUtc: e.selectedDueDate?.toUtc(),
          ),
        )
        .toList();

    context.read<AssignmentFollowUpCubit>().save(
      FollowUpAssignment(
        lessonSessionId: _sessionId!,
        summary: _existing!.summary,
        coveredTopics: _existing!.coveredTopics,
        recommendations: _existing!.recommendations,
        visibility: _existing!.visibility,
        assignments: assignmentItems,
      ),
    );
  }

  String _sessionLabel(LessonSession session) {
    final date = session.plannedStartAtUtc;
    final dateLabel = date == null
        ? ''
        : ' · ${DateFormat.yMd(Localizations.localeOf(context).toString()).add_Hm().format(date.toLocal())}';
    return '${_names[session.studentId] ?? session.studentId} · ${session.subject}$dateLabel';
  }

  String _formatDate(DateTime date) => DateFormat.yMMMMd(
    Localizations.localeOf(context).toString(),
  ).format(date);
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            color: AppColors.textPrimary,
          ),
          Expanded(
            child: Text(
              AppLocalizations.of(context).audit_assignTitle,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _AssignmentEntryCard extends StatelessWidget {
  const _AssignmentEntryCard({
    required this.index,
    required this.entry,
    required this.canRemove,
    required this.onRemove,
    required this.onPickDate,
  });

  final int index;
  final _AssignmentEntry entry;
  final bool canRemove;
  final VoidCallback onRemove;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.accentBlue.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${index + 1}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.accentBlue,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${AppLocalizations.of(context).audit_assignment} ${index + 1}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (canRemove)
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline_rounded),
                  color: AppColors.accentRed,
                  iconSize: 20,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: entry.titleController,
            labelText: AppLocalizations.of(context).audit_assignmentHeading,
            hintText: AppLocalizations.of(context).audit_assignmentHint,
            textCapitalization: TextCapitalization.sentences,
            validator: index == 0
                ? (v) => (v == null || v.trim().isEmpty)
                      ? AppLocalizations.of(context).audit_assignmentRequired
                      : null
                : null,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: entry.descriptionController,
            labelText: AppLocalizations.of(context).audit_description,
            hintText: AppLocalizations.of(context).audit_descriptionHint,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: entry.dueDateController,
            labelText: AppLocalizations.of(context).audit_dueDate,
            hintText: AppLocalizations.of(context).audit_dateHint,
            readOnly: true,
            onTap: onPickDate,
            suffixIcon: const Icon(Icons.event_rounded),
          ),
        ],
      ),
    );
  }
}

class _AddAssignmentButton extends StatelessWidget {
  const _AddAssignmentButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.accentBlue.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(Icons.add_rounded, color: AppColors.accentBlue, size: 20),
            const SizedBox(width: 8),
            Text(
              AppLocalizations.of(context).audit_addAssignment,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.accentBlue,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
