import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/role_header/header_profile_cubit.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class StudentProfileEditPage extends StatefulWidget {
  const StudentProfileEditPage({super.key});
  @override
  State<StudentProfileEditPage> createState() => _StudentProfileEditPageState();
}

class _StudentProfileEditPageState extends State<StudentProfileEditPage> {
  final _form = GlobalKey<FormState>();
  final _fields = List.generate(6, (_) => TextEditingController());
  StudentProfile? _profile;
  String _exam = 'None';
  String? _error;
  bool _loading = true, _saving = false;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await injector<StudentRepository>().getByUser(
        context.read<AuthCubit>().state.session!.userId,
      );
      if (!mounted || generation != _generation) return;
      if (profile != null) {
        final values = [
          profile.fullName,
          profile.gradeLevel,
          profile.contactEmail ?? '',
          profile.contactPhone ?? '',
          profile.goalSummary ?? '',
          profile.dateOfBirth?.toIso8601String().split('T').first ?? '',
        ];
        for (var i = 0; i < values.length; i++) {
          _fields[i].text = values[i];
        }
        _exam = profile.targetExam;
      }
      setState(() {
        _profile = profile;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (mounted && generation == _generation) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  DateTime? _birth() {
    final value = _fields[5].text.trim();
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return null;
    final parsed = DateTime.tryParse(value);
    return parsed?.toIso8601String().split('T').first == value ? parsed : null;
  }

  void _reloadHeaderProfile(BuildContext context) {
    try {
      unawaited(context.read<HeaderProfileCubit>().reload());
    } on ProviderNotFoundException {
      // Test/izole agac: baslik cubit'i yok.
    }
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final p = _profile!;
    try {
      await injector<StudentRepository>().updateOwnProfile(
        StudentProfile(
          id: p.id,
          fullName: _fields[0].text.trim(),
          gradeLevel: _fields[1].text.trim(),
          origin: p.origin,
          subjects: p.subjects,
          contactEmail: _fields[2].text.trim(),
          contactPhone: _fields[3].text.trim(),
          goalSummary: _fields[4].text.trim(),
          targetExam: _exam,
          dateOfBirth: _birth(),
        ),
      );
      if (!mounted) return;
      _reloadHeaderProfile(context);
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _saving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = [
      l.p21_fullName,
      l.p21_grade,
      l.p21_email,
      l.p21_phone,
      l.p21_goal,
      l.p21_birthDate,
    ];
    return RoleScaffold(
      semanticTitle: l.p21_editOwnProfile,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _profile == null
          ? ErrorStateView(
              message: _error ?? l.p21_profileMissing,
              onRetry: _load,
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _form,
                child: Column(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextFormField(
                          controller: _fields[i],
                          enabled: !_saving,
                          decoration: InputDecoration(labelText: labels[i]),
                          keyboardType: i == 2
                              ? TextInputType.emailAddress
                              : i == 3
                              ? TextInputType.phone
                              : TextInputType.text,
                          validator: (value) =>
                              i < 2 && (value?.trim().isEmpty ?? true)
                              ? l.p21_required
                              : i == 5 &&
                                    value!.trim().isNotEmpty &&
                                    _birth() == null
                              ? l.p21_invalidDate
                              : null,
                        ),
                      ),
                    DropdownButtonFormField<String>(
                      initialValue: _exam,
                      decoration: InputDecoration(labelText: l.p21_targetExam),
                      items: [
                        for (final exam in [
                          'None',
                          'LGS',
                          'TYT',
                          'AYT',
                          'YDS',
                          'School',
                          'Other',
                        ])
                          DropdownMenuItem(
                            value: exam,
                            child: Text(switch (exam) {
                              'None' => l.p21_examNone,
                              'School' => l.p21_examSchool,
                              'Other' => l.p21_examOther,
                              _ => exam,
                            }),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _exam = value!),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(_error!),
                      ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(l.common_save),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
