import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/scheduling_contracts.dart';
import 'reschedule_lesson_sheet.dart';

class TimeOffSheet extends StatefulWidget {
  const TimeOffSheet({
    super.key,
    required this.teacher,
    required this.initialDate,
  });
  final String teacher;
  final DateTime initialDate;
  @override
  State<TimeOffSheet> createState() => _TimeOffSheetState();
}

class _TimeOffSheetState extends State<TimeOffSheet> {
  final title = TextEditingController();
  final form = GlobalKey<FormState>();
  late DateTime start = widget.initialDate,
      end = DateTime(
        widget.initialDate.year,
        widget.initialDate.month,
        widget.initialDate.day + 1,
      );
  bool allDay = true, busy = false;
  String type = 'Holiday';
  String? error;
  List<TimeOffBlock> blocks = [];
  List<LessonSchedule> conflicts = [];
  final repo = injector<SchedulingRepository>();
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (mounted) setState(() => busy = true);
    try {
      final rows = await repo.listTimeOff(
        widget.teacher,
        DateTime(start.year, start.month - 1).toUtc(),
        DateTime(end.year, end.month + 2).toUtc(),
      );
      if (mounted) setState(() => blocks = rows);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> create() async {
    if (busy || !form.currentState!.validate()) return;
    final a = allDay ? DateTime(start.year, start.month, start.day) : start;
    final b = allDay ? DateTime(end.year, end.month, end.day) : end;
    if (!b.isAfter(a)) {
      setState(
        () => error = AppLocalizations.of(context).p21schedule_invalidRange,
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await repo.createTimeOff(
        widget.teacher,
        TimeOffBlock(
          id: '',
          title: title.text.trim(),
          type: type,
          startAtUtc: a.toUtc(),
          endAtUtc: b.toUtc(),
          isAllDay: allDay,
        ),
      );
      if (!mounted) return;
      setState(() => conflicts = result.conflictingLessons);
      await load();
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(TimeOffBlock block) async {
    if (busy) return;
    final l = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.p21schedule_deleteBlock),
        content: Text(block.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.common_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.scheduling_delete),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await repo.deleteTimeOff(widget.teacher, block.id);
      if (mounted) await load();
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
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
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.p21schedule_timeOff,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              TextFormField(
                controller: title,
                enabled: !busy,
                maxLength: 200,
                decoration: InputDecoration(labelText: l.p21schedule_title),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? l.p21_required : null,
              ),
              DropdownButtonFormField<String>(
                initialValue: type,
                items: [
                  DropdownMenuItem(
                    value: 'Holiday',
                    child: Text(l.p21schedule_holiday),
                  ),
                  DropdownMenuItem(
                    value: 'Leave',
                    child: Text(l.p21schedule_leave),
                  ),
                  DropdownMenuItem(
                    value: 'Official',
                    child: Text(l.p21schedule_official),
                  ),
                  DropdownMenuItem(
                    value: 'Other',
                    child: Text(l.p21schedule_other),
                  ),
                ],
                onChanged: busy ? null : (v) => setState(() => type = v!),
              ),
              SwitchListTile(
                title: Text(l.scheduling_allDay),
                value: allDay,
                onChanged: busy ? null : (v) => setState(() => allDay = v),
              ),
              ScheduleDateField(
                label: l.p21schedule_start,
                value: start,
                dateOnly: allDay,
                enabled: !busy,
                onChanged: (v) => setState(() => start = v),
              ),
              ScheduleDateField(
                label: allDay ? l.p21schedule_endExclusive : l.p21schedule_end,
                value: end,
                dateOnly: allDay,
                enabled: !busy,
                onChanged: (v) => setState(() => end = v),
              ),
              if (error != null) Text(error!),
              if (busy) const LinearProgressIndicator(),
              FilledButton(
                onPressed: busy ? null : create,
                child: Text(l.common_save),
              ),
              if (conflicts.isNotEmpty) ...[
                Text(l.p21schedule_conflicts),
                ...conflicts.map(
                  (v) => ListTile(
                    title: Text(v.subject),
                    subtitle: Text(
                      DateFormat.yMMMd(
                        Localizations.localeOf(context).toString(),
                      ).add_Hm().format(v.startAtUtc.toLocal()),
                    ),
                  ),
                ),
              ],
              ...blocks.map(
                (v) => ListTile(
                  title: Text(v.title),
                  subtitle: Text(
                    '${DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(v.startAtUtc.toLocal())} – ${DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(v.endAtUtc.toLocal())}',
                  ),
                  trailing: IconButton(
                    tooltip: l.scheduling_delete,
                    onPressed: busy ? null : () => remove(v),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: busy ? null : load,
                child: Text(l.p21schedule_refresh),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
