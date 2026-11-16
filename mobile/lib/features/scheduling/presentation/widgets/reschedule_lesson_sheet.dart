import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/scheduling_contracts.dart';
import 'occurrence_scope_sheet.dart';

Future<bool> showRescheduleLessonSheet(
  BuildContext context,
  LessonSchedule lesson,
) async {
  final scope = lesson.isRecurring
      ? await showOccurrenceScopeSheet(context)
      : OccurrenceScope.single;
  if (scope == null || !context.mounted) return false;
  return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (_) => RescheduleLessonSheet(lesson: lesson, scope: scope),
      ) ??
      false;
}

class RescheduleLessonSheet extends StatefulWidget {
  const RescheduleLessonSheet({
    super.key,
    required this.lesson,
    required this.scope,
  });
  final LessonSchedule lesson;
  final OccurrenceScope scope;
  @override
  State<RescheduleLessonSheet> createState() => _RescheduleLessonSheetState();
}

class _RescheduleLessonSheetState extends State<RescheduleLessonSheet> {
  late DateTime start = widget.lesson.startAtUtc.toLocal(),
      end = widget.lesson.endAtUtc.toLocal();
  final note = TextEditingController();
  bool saving = false;
  String? error;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    final l = AppLocalizations.of(context);
    if (!end.isAfter(start)) {
      setState(() => error = l.p21schedule_invalidRange);
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    Future<void> send(bool allow) async {
      await injector<SchedulingRepository>().rescheduleLesson(
        lesson: widget.lesson,
        scope: widget.scope,
        newStartAtUtc: start.toUtc(),
        newEndAtUtc: end.toUtc(),
        note: note.text.trim(),
        allowTimeOffOverride: allow,
      );
    }

    try {
      await send(false);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'scheduling.time_off_conflict') {
        final allow = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(l.p21schedule_override),
            content: Text(l.p21schedule_overrideHint),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: Text(l.common_cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(l.common_continue),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (allow == true) {
          try {
            await send(true);
            if (mounted) Navigator.pop(context, true);
          } on ApiException catch (second) {
            if (mounted) setState(() => error = second.message);
          }
        }
      } else {
        setState(() => error = e.message);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.p21schedule_reschedule,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            ScheduleDateField(
              label: l.p21schedule_start,
              value: start,
              enabled: !saving,
              onChanged: (v) => setState(() => start = v),
            ),
            ScheduleDateField(
              label: l.p21schedule_end,
              value: end,
              enabled: !saving,
              onChanged: (v) => setState(() => end = v),
            ),
            TextField(
              controller: note,
              enabled: !saving,
              maxLength: 1000,
              decoration: InputDecoration(labelText: l.p21schedule_note),
            ),
            if (error != null) Text(error!),
            FilledButton(
              onPressed: saving ? null : save,
              child: Text(l.common_save),
            ),
          ],
        ),
      ),
    );
  }
}

class ScheduleDateField extends StatelessWidget {
  const ScheduleDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.dateOnly = false,
  });
  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final bool enabled, dateOnly;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(
      DateFormat(
        dateOnly ? 'yMMMd' : 'yMMMd HH:mm',
        Localizations.localeOf(context).toString(),
      ).format(value),
    ),
    trailing: const Icon(Icons.calendar_month),
    onTap: !enabled
        ? null
        : () async {
            final date = await showDatePicker(
              context: context,
              initialDate: value,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (date == null || !context.mounted) return;
            final time = dateOnly
                ? const TimeOfDay(hour: 0, minute: 0)
                : await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(value),
                  );
            if (time != null) {
              onChanged(
                DateTime(
                  date.year,
                  date.month,
                  date.day,
                  time.hour,
                  time.minute,
                ),
              );
            }
          },
  );
}
