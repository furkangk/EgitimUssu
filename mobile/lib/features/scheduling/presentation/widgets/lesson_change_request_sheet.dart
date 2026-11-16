import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../domain/scheduling_contracts.dart';
import '../cubit/student_lesson_requests_cubit.dart';

class LessonChangeRequestSheet extends StatefulWidget {
  const LessonChangeRequestSheet({
    super.key,
    required this.studentId,
    required this.occurrence,
    required this.kind,
    required this.cubit,
  });
  final String studentId;
  final CalendarOccurrence occurrence;
  final LessonChangeRequestKind kind;
  final StudentLessonRequestsCubit cubit;
  @override
  State<LessonChangeRequestSheet> createState() =>
      _LessonChangeRequestSheetState();
}

class _LessonChangeRequestSheetState extends State<LessonChangeRequestSheet> {
  final form = GlobalKey<FormState>();
  final reason = TextEditingController();
  late DateTime start = widget.occurrence.startAtUtc.toLocal(),
      end = widget.occurrence.endAtUtc.toLocal();
  String? error;
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> pick(bool first) async {
    final value = first ? start : end;
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: value.isBefore(now) ? now : value,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(value),
    );
    if (time == null || !mounted) return;
    setState(() {
      final date = DateTime(
        day.year,
        day.month,
        day.day,
        time.hour,
        time.minute,
      );
      if (first) {
        start = date;
      } else {
        end = date;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cancel = widget.kind == LessonChangeRequestKind.cancel;
    final format = DateFormat.yMMMd(
      Localizations.localeOf(context).toString(),
    ).add_Hm();
    return BlocBuilder<StudentLessonRequestsCubit, StudentLessonRequestsState>(
      bloc: widget.cubit,
      builder: (context, state) {
        final blocked = state.items.any(
          (r) =>
              r.lessonScheduleId == widget.occurrence.entryId &&
              r.occurrenceStartAtUtc?.isAtSameMomentAs(
                    widget.occurrence.occurrenceKeyUtc,
                  ) ==
                  true &&
              r.status == 'Pending',
        );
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
                    cancel ? l.p21request_cancel : l.p21request_reschedule,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(format.format(widget.occurrence.startAtUtc.toLocal())),
                  Text(l.p21request_hint),
                  if (blocked) Text(l.p21request_pending),
                  if (!cancel) ...[
                    TextButton(
                      onPressed: state.saving ? null : () => pick(true),
                      child: Text(
                        '${l.p21schedule_start}: ${format.format(start)}',
                      ),
                    ),
                    TextButton(
                      onPressed: state.saving ? null : () => pick(false),
                      child: Text(
                        '${l.p21schedule_end}: ${format.format(end)}',
                      ),
                    ),
                  ],
                  TextFormField(
                    controller: reason,
                    enabled: !state.saving,
                    maxLength: 500,
                    minLines: 2,
                    maxLines: 4,
                    decoration: InputDecoration(labelText: l.p21request_reason),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? l.common_requiredField
                        : null,
                  ),
                  if (state.saving) const LinearProgressIndicator(),
                  if (error ?? state.error case final String message)
                    Text(message),
                  FilledButton(
                    onPressed: state.saving || state.loading || blocked
                        ? null
                        : () async {
                            if (!form.currentState!.validate()) return;
                            if (!cancel &&
                                (!start.isAfter(DateTime.now()) ||
                                    !end.isAfter(start))) {
                              setState(() => error = l.p21request_future);
                              return;
                            }
                            setState(() => error = null);
                            final ok = await widget.cubit.submit(
                              studentId: widget.studentId,
                              lessonId: widget.occurrence.entryId,
                              occurrenceStartAtUtc:
                                  widget.occurrence.occurrenceKeyUtc,
                              kind: widget.kind,
                              reason: reason.text.trim(),
                              proposedStartAtUtc: cancel ? null : start.toUtc(),
                              proposedEndAtUtc: cancel ? null : end.toUtc(),
                            );
                            if (ok && context.mounted) {
                              Navigator.pop(context, true);
                            }
                          },
                    child: Text(l.p21request_submit),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
