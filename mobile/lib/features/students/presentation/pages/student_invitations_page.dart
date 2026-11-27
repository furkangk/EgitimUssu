import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/invite_code_card.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/student_contracts.dart';
import '../../domain/student_invitation_contracts.dart';
import '../cubit/student_invitations_cubit.dart';

class StudentInvitationsPage extends StatefulWidget {
  const StudentInvitationsPage({super.key});
  @override
  State<StudentInvitationsPage> createState() => _StudentInvitationsPageState();
}

class _StudentInvitationsPageState extends State<StudentInvitationsPage> {
  late final StudentInvitationsCubit _cubit;
  List<StudentProfile> _students = [];
  String? _studentId, _error;
  bool _loadingStudents = true, _parent = false;
  @override
  void initState() {
    super.initState();
    final id = context.read<AuthCubit>().state.session!.userId;
    _cubit = StudentInvitationsCubit(
      injector<StudentInvitationRepository>(),
      id,
    );
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loadingStudents = true;
      _error = null;
    });
    await _cubit.load();
    try {
      final students = await injector<StudentRepository>().listByTeacher(
        _cubit.teacherId,
      );
      if (!mounted) return;
      setState(() {
        _students = students.where((s) => !s.isArchived).toList();
        if (!_students.any((s) => s.id == _studentId)) _studentId = null;
        _loadingStudents = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loadingStudents = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return RoleScaffold(
      semanticTitle: l.p21_invitations,
      body: BlocBuilder<StudentInvitationsCubit, StudentInvitationsState>(
        bloc: _cubit,
        builder: (context, state) {
          if (state.loading || _loadingStudents) {
            return LoadingStateView(message: l.p19list_loading);
          }
          if (_error != null) {
            return ErrorStateView(message: _error!, onRetry: _load);
          }
          return RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(l.p21_invitationHelp),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _studentId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.p21_selectStudent),
                  items: _students
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(s.fullName),
                        ),
                      )
                      .toList(),
                  onChanged: state.saving
                      ? null
                      : (value) => setState(() => _studentId = value),
                ),
                SwitchListTile(
                  title: Text(l.p21_parent),
                  value: _parent,
                  onChanged: state.saving
                      ? null
                      : (value) => setState(() => _parent = value),
                ),
                FilledButton(
                  onPressed: state.saving || _studentId == null
                      ? null
                      : () => _cubit.create(_studentId!, parent: _parent),
                  child: Text(l.p21_createCode),
                ),
                if (state.error != null)
                  ErrorStateView(message: state.error!, onRetry: _load),
                if (state.items.isEmpty)
                  EmptyStateView(
                    title: l.p21_emptyInvites,
                    subtitle: l.p21_invitationHelp,
                  ),
                ...state.items.map(
                  (i) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _students
                                    .where((s) => s.id == i.studentId)
                                    .firstOrNull
                                    ?.fullName ??
                                l.p21_student,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${i.kind == 'Parent' ? l.p21_parent : l.p21_student} · ${_status(i.status, l)}',
                          ),
                          if (i.code != null && i.expiresOnUtc != null)
                            InviteCodeCard(
                              code: i.code!,
                              expiresOnUtc: i.expiresOnUtc!,
                            ),
                          if (i.pending)
                            Wrap(
                              spacing: 8,
                              children: [
                                TextButton(
                                  onPressed: state.saving
                                      ? null
                                      : () => _cubit.create(
                                          i.studentId,
                                          parent: i.kind == 'Parent',
                                        ),
                                  child: Text(l.p21_renew),
                                ),
                                TextButton(
                                  onPressed: state.saving
                                      ? null
                                      : () async {
                                          final confirmed =
                                              await showDialog<bool>(
                                                context: context,
                                                builder: (context) =>
                                                    AlertDialog(
                                                      title: Text(
                                                        l.p21_cancelInvite,
                                                      ),
                                                      content: Text(
                                                        l.p21_cancelQuestion,
                                                      ),
                                                      actions: [
                                                        TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                context,
                                                                false,
                                                              ),
                                                          child: Text(
                                                            l.finance_vazgec,
                                                          ),
                                                        ),
                                                        TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                context,
                                                                true,
                                                              ),
                                                          child: Text(
                                                            l.p21_cancelInvite,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                              );
                                          if (confirmed == true && mounted) {
                                            await _cubit.cancel(i);
                                          }
                                        },
                                  child: Text(l.p21_cancelInvite),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _status(String status, AppLocalizations l) => switch (status) {
    'Pending' || 'InviteSent' => l.p21_pending,
    'Claimed' || 'Linked' => l.p21_linked,
    'Cancelled' => l.p21_cancelled,
    'Expired' => l.p21_expired,
    _ => l.p21_rejected,
  };
}
