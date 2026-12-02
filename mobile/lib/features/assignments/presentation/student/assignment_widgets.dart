import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_logic.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_teachers.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// ÖD2 ortak parçaları: tarih karosu, haplar, liste satırı ve metin eşlemeleri.

/// Türkçe büyük harf ("Nis" → "NİS"); `toUpperCase` i/ı ayrımını bilmez.
String trUpper(String s) =>
    s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

/// "26 Kas" (yerel).
String shortDayOf(DateTime utcOrLocal) =>
    SchedulingFormat.dayChip(utcOrLocal.toLocal());

/// "28 Kasım Cumartesi" (yerel gün).
String dayHeaderOf(DateTime local) => SchedulingFormat.dayHeader(local);

/// "24 Kas 21:10" (yerel).
String stampOf(DateTime utc) =>
    '${SchedulingFormat.dayChip(utc.toLocal())} ${SchedulingFormat.hm(utc)}';

String teacherLineOf(
  AssignmentItem item,
  Map<String, AssignmentTeacher> teachers,
  AppLocalizations l,
) {
  final t = teachers[item.teacherUserId ?? ''];
  return (t ?? const AssignmentTeacher()).line(l.myAssignments_teacherFallback);
}

String teacherNameOf(
  AssignmentItem item,
  Map<String, AssignmentTeacher> teachers,
  AppLocalizations l,
) {
  final name = teachers[item.teacherUserId ?? '']?.name?.trim();
  return (name == null || name.isEmpty)
      ? l.myAssignments_teacherFallback
      : name;
}

String groupLabel(AssignmentGroup g, AppLocalizations l) => switch (g) {
  AssignmentGroup.overdue => l.myAssignments_groupOverdue,
  AssignmentGroup.thisWeek => l.myAssignments_groupThisWeek,
  AssignmentGroup.later => l.myAssignments_groupLater,
  AssignmentGroup.undated => l.myAssignments_groupUndated,
  AssignmentGroup.withTeacher => l.myAssignments_groupWithTeacher,
};

/// Tarih karosu: gün + ay kısaltması; tarihsizde takvim ikonu.
class DueTile extends StatelessWidget {
  const DueTile({
    super.key,
    required this.item,
    required this.now,
    this.large = false,
  });

  final AssignmentItem item;
  final DateTime now;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final tone = dueTileTone(item, now);
    final (Color bg, Color fg) = large
        ? switch (tone) {
            DueTileTone.overdue => (AppColors.error, AppColors.surface),
            DueTileTone.undated => (AppColors.divider, AppColors.textBody),
            _ => (AppColors.primary, AppColors.surface),
          }
        : switch (tone) {
            DueTileTone.overdue => (AppColors.error, AppColors.surface),
            DueTileTone.soon => (AppColors.errorSurfaceStrong, AppColors.error),
            DueTileTone.upcoming => (AppColors.primaryLight, AppColors.primary),
            DueTileTone.neutral => (AppColors.divider, AppColors.textPrimary),
            DueTileTone.undated => (AppColors.divider, AppColors.textBody),
          };
    final day = dueLocalDay(item);
    return ExcludeSemantics(
      child: Container(
        width: large ? 56 : 44,
        height: large ? 60 : 48,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(large ? 14 : 12),
        ),
        alignment: Alignment.center,
        child: day == null
            ? Icon(
                Icons.calendar_today_outlined,
                size: large ? 22 : 20,
                color: fg,
              )
            // Sabit boyutlu karo: büyük yazı ölçeğinde içerik küçülür, taşmaz.
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        color: fg,
                        fontSize: large ? 22 : 17,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      trUpper(SchedulingFormat.dayChip(day).split(' ').last),
                      style: TextStyle(
                        color: fg,
                        fontSize: large ? 11 : 10,
                        height: 1.1,
                        letterSpacing: 0.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class AssignmentChipPill extends StatelessWidget {
  const AssignmentChipPill({super.key, required this.chip, required this.item});

  final AssignmentChip chip;
  final AssignmentItem item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (String text, Color bg, Color fg) = switch (chip) {
      AssignmentChip.revision => (
        l.myAssignments_chipRevision,
        AppColors.warningSurfaceStrong,
        AppColors.warningText,
      ),
      AssignmentChip.noFile => (
        l.myAssignments_chipNoFile,
        AppColors.divider,
        AppColors.textBody,
      ),
      AssignmentChip.approved => (
        l.myAssignments_chipApproved,
        AppColors.successSurface,
        AppColors.successText,
      ),
      AssignmentChip.score => (
        l.myAssignments_chipScore(item.score ?? 0),
        AppColors.primary,
        AppColors.surface,
      ),
      AssignmentChip.late => (
        l.myAssignments_chipLate,
        AppColors.warningSurfaceStrong,
        AppColors.warningText,
      ),
      AssignmentChip.cancelled => (
        l.myAssignments_chipCancelled,
        AppColors.divider,
        AppColors.textBody,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Liste satırı: tarih karosu · başlık · öğretmen · haplar · göreli metin · ›.
class AssignmentRow extends StatelessWidget {
  const AssignmentRow({
    super.key,
    required this.item,
    required this.teacherLine,
    required this.now,
    required this.onTap,
    this.muted = false,
  });

  final AssignmentItem item;
  final String teacherLine;
  final DateTime now;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rel = relativeDue(item, now);
    final (String relText, bool urgent) = switch (rel.kind) {
      RelativeDueKind.none => ('', false),
      RelativeDueKind.daysPast => (l.myAssignments_relDaysPast(rel.days), true),
      RelativeDueKind.today => (l.myAssignments_relToday, true),
      RelativeDueKind.tomorrow => (l.myAssignments_relTomorrow, true),
      RelativeDueKind.weekday => (
        SchedulingFormat.weekdayLong(rel.day!),
        false,
      ),
      RelativeDueKind.daysLeft => (
        l.myAssignments_relDaysLeft(rel.days),
        false,
      ),
      RelativeDueKind.submittedOn => (shortDayOf(rel.day!), false),
    };
    final chips = assignmentChips(item);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Row(
            children: <Widget>[
              DueTile(item: item, now: now),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.33,
                        fontWeight: FontWeight.w600,
                        color: muted
                            ? AppColors.textBody
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      teacherLine,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.38,
                        color: AppColors.textBody,
                      ),
                    ),
                    if (chips.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          for (final c in chips)
                            AssignmentChipPill(chip: c, item: item),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (relText.isNotEmpty) ...<Widget>[
                const SizedBox(width: 8),
                // Dar ekranda/büyük yazıda iki satıra iner, satırı taşırmaz.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 88),
                  child: Text(
                    relText,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: urgent ? AppColors.error : AppColors.textBody,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.navInactive,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Beyaz, ince çerçeveli kutu (Ç7 kart belirteçleri).
class AssignmentBox extends StatelessWidget {
  const AssignmentBox({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.navBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}
