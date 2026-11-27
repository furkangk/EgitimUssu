import 'package:egitim_ussu_mobile/core/money/money.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/teacher_profile_contracts.dart';
import '../cubit/teacher_profile_cubit.dart';

class TeacherProfileForm extends StatefulWidget {
  const TeacherProfileForm({super.key, required this.saving});
  final bool saving;
  @override
  State<TeacherProfileForm> createState() => _TeacherProfileFormState();
}

class _TeacherProfileFormState extends State<TeacherProfileForm> {
  final _key = GlobalKey<FormState>();
  final _fields = List.generate(8, (_) => TextEditingController());
  String _currency = 'TRY', _format = 'Online';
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
      l.finance_adSoyad,
      l.teacherProfile_subject,
      l.teacherProfile_city,
      l.teacherProfile_district,
      l.teacherProfile_education,
      l.p21_years,
      l.teacherProfile_hourlyRate,
      l.teacherProfile_about,
    ];
    return Form(
      key: _key,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.p21_createProfile,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            for (var i = 0; i < _fields.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextFormField(
                  key: Key('teacher-create-$i'),
                  controller: _fields[i],
                  enabled: !widget.saving,
                  decoration: InputDecoration(labelText: labels[i]),
                  keyboardType: i == 5 || i == 6
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : TextInputType.text,
                  validator: (value) {
                    if (i == 7) return null;
                    if ((value ?? '').trim().isEmpty) return l.p21_required;
                    if (i == 5 &&
                        (int.tryParse(value!) == null || int.parse(value) < 0)) {
                      return l.p21_invalidNumber;
                    }
                    if (i == 6) {
                      try {
                        Money.parseTr(value!);
                      } on FormatException {
                        return l.p21_invalidNumber;
                      }
                    }
                    return null;
                  },
                ),
              ),
            DropdownButtonFormField<String>(
              initialValue: _currency,
              decoration: InputDecoration(labelText: l.p21_currency),
              items: [
                'TRY',
                'USD',
                'EUR',
              ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: widget.saving
                  ? null
                  : (v) => setState(() => _currency = v!),
            ),
            DropdownButtonFormField<String>(
              initialValue: _format,
              decoration: InputDecoration(labelText: l.p21_format),
              items: [
                DropdownMenuItem(
                  value: 'Online',
                  child: Text(l.lessonDetail_online),
                ),
                DropdownMenuItem(
                  value: 'InPerson',
                  child: Text(l.lessonSessions_inPerson),
                ),
                DropdownMenuItem(
                  value: 'Hybrid',
                  child: Text(l.teacherProfile_onlineInPerson),
                ),
              ],
              onChanged: widget.saving
                  ? null
                  : (v) => setState(() => _format = v!),
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('teacher-create-submit'),
              onPressed: widget.saving
                  ? null
                  : () {
                      if (!_key.currentState!.validate()) return;
                      final session = context.read<AuthCubit>().state.session!;
                      context.read<TeacherProfileCubit>().save(
                        TeacherProfile(
                          id: '',
                          userId: session.userId,
                          fullName: _fields[0].text.trim(),
                          subject: _fields[1].text.trim(),
                          city: _fields[2].text.trim(),
                          district: _fields[3].text.trim(),
                          educationLevel: _fields[4].text.trim(),
                          experienceYears: int.parse(_fields[5].text),
                          hourlyRateAmount: Money.parseTr(
                            _fields[6].text,
                            _currency,
                          ).toJsonAmount().toDouble(),
                          biography: _fields[7].text.trim(),
                          currency: _currency,
                          lessonFormat: _format,
                          availabilitySlots: const [],
                        ),
                        successMessage: l.teacherProfile_saveProfile,
                      );
                    },
              child: Text(l.p21_createProfile),
            ),
          ],
        ),
      ),
    );
  }
}
