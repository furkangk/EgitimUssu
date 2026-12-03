import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/child_assignment_item.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/assignments/parent_assignments_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Veli Ödevler VÖ1 gövdesi: özet çubuğu, son güne göre gruplar ve katlı
/// Onaylananlar. Satıra dokununca ayrıntı yerinde açılır; aynı anda tek satır
/// açıktır. Salt okunur. Çocuk değişince durum sıfırlansın diye çağıran
/// `ValueKey(studentId)` verir.
class ParentAssignmentsView extends StatefulWidget {
  const ParentAssignmentsView({
    super.key,
    required this.items,
    required this.childName,
    this.now,
  });

  final List<ChildAssignmentItem> items;

  /// Çocuğun ilk adı; yoksa adsız başlıklar kullanılır.
  final String? childName;

  /// Testler için sabit saat; verilmezse cihaz saati.
  final DateTime? now;

  @override
  State<ParentAssignmentsView> createState() => _ParentAssignmentsViewState();
}

class _ParentAssignmentsViewState extends State<ParentAssignmentsView> {
  String? _openId;
  bool _showApproved = false;

  void _toggle(String id) =>
      setState(() => _openId = _openId == id ? null : id);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = widget.now ?? DateTime.now();
    final name = childFirstName(widget.childName);
    if (widget.items.isEmpty) {
      return _EmptyCard(
        title: name == null
            ? l.parentAssignments_emptyTitleNoName
            : l.parentAssignments_emptyTitle(name, turkishGenitiveSuffix(name)),
        body: l.parentAssignments_emptyBody,
      );
    }
    final sections = groupChildAssignments(widget.items, now);
    final counts = countChildAssignments(widget.items, now);
    final subject = name ?? l.parentAssignments_childFallback;
    Widget row(ChildAssignmentItem item, {bool muted = false}) =>
        _AssignmentRow(
          item: item,
          now: now,
          childName: subject,
          open: _openId == item.id,
          muted: muted,
          onToggle: () => _toggle(item.id),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SummaryCard(
          title: name == null
              ? l.parentAssignments_summaryTitleNoName(counts.total)
              : l.parentAssignments_summaryTitle(
                  name,
                  turkishGenitiveSuffix(name),
                  counts.total,
                ),
          counts: counts,
        ),
        for (final group in sections.groups) ...<Widget>[
          const SizedBox(height: 14),
          _GroupHeader(
            text: _groupLabel(l, group.key),
            color: group.key == ParentAssignmentGroup.overdue
                ? AppColors.errorText
                : AppColors.textBody,
          ),
          const SizedBox(height: 8),
          _ListCard(children: [for (final item in group.value) row(item)]),
        ],
        if (sections.approved.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          _ListCard(
            children: <Widget>[
              _ApprovedHeader(
                count: sections.approved.length,
                open: _showApproved,
                onToggle: () => setState(() => _showApproved = !_showApproved),
              ),
              if (_showApproved)
                for (final item in sections.approved) row(item, muted: true),
            ],
          ),
        ],
      ],
    );
  }
}

String _groupLabel(AppLocalizations l, ParentAssignmentGroup g) => switch (g) {
  ParentAssignmentGroup.overdue => l.parentAssignments_groupOverdue,
  ParentAssignmentGroup.thisWeek => l.parentAssignments_groupThisWeek,
  ParentAssignmentGroup.later => l.parentAssignments_groupLater,
  ParentAssignmentGroup.undated => l.parentAssignments_groupUndated,
  ParentAssignmentGroup.withTeacher => l.parentAssignments_groupWithTeacher,
};

BoxDecoration _cardDecoration() => BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(20),
  border: Border.all(color: AppColors.border),
  boxShadow: AppShadows.soft,
);

/// "27 Kasım Cuma" / "Friday, November 27" (dilin kendi sırası).
String _fullDay(String locale, DateTime localDay) =>
    DateFormat.MMMMEEEEd(locale).format(localDay);

/// "24 Kasım" (yerel).
String _dayMonth(String locale, DateTime utc) =>
    DateFormat('d MMMM', locale).format(utc.toLocal());

/// "24 Kasım 21:10" (yerel).
String _stamp(String locale, DateTime utc) {
  final local = utc.toLocal();
  return '${DateFormat('d MMMM', locale).format(local)} '
      '${DateFormat.Hm(locale).format(local)}';
}

/// "Ayşe Kaya · Matematik"; eksik parça atlanır, ikisi de yoksa boş.
String _teacherLine(ChildAssignmentItem item) => <String?>[
  item.teacherName,
  item.subject,
].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');

String? _text(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: _cardDecoration(),
      child: Column(
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.assignment_turned_in_outlined,
                size: 22,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              height: 20 / 13.5,
              color: AppColors.textBody,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.title, required this.counts});

  final String title;
  final ParentAssignmentCounts counts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final segments = <(int, Color, String)>[
      (counts.overdue, AppColors.errorText, l.parentAssignments_legendOverdue),
      (counts.todo, AppColors.primary, l.parentAssignments_legendTodo),
      (
        counts.withTeacher,
        AppColors.accentBlue,
        l.parentAssignments_legendWithTeacher,
      ),
      (
        counts.approved,
        AppColors.accentGreen,
        l.parentAssignments_legendApproved,
      ),
    ].where((s) => s.$1 > 0).toList();
    return Semantics(
      container: true,
      label: l.parentAssignments_summaryLabel,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  height: 22 / 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            ExcludeSemantics(
              child: SizedBox(
                key: const ValueKey<String>('parent-assignments-bar'),
                height: 10,
                child: Row(
                  // Dilimler çubuğun tam yüksekliğini alır.
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var i = 0; i < segments.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: 3),
                      Expanded(
                        flex: segments[i].$1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: segments[i].$2,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: <Widget>[
                for (final s in segments)
                  Semantics(
                    label: '${s.$1} ${s.$3}',
                    excludeSemantics: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: s.$2,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${s.$1}',
                          style: const TextStyle(
                            fontSize: 13,
                            height: 18 / 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          s.$3,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 18 / 13,
                            color: AppColors.textBody,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            height: 18 / 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// Satırları ince çizgiyle ayıran beyaz kart.
class _ListCard extends StatelessWidget {
  const _ListCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _cardDecoration(),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < children.length; i++) ...<Widget>[
              if (i > 0)
                const Divider(
                  height: 1,
                  thickness: 1,
                  color: AppColors.navBorder,
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron({required this.open, this.size = 18});

  final bool open;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedRotation(
        turns: open ? 0.5 : 0,
        duration: MediaQuery.of(context).disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 180),
        child: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: size,
          color: AppColors.navInactive,
        ),
      ),
    );
  }
}

class _ApprovedHeader extends StatelessWidget {
  const _ApprovedHeader({
    required this.count,
    required this.open,
    required this.onToggle,
  });

  final int count;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        key: const ValueKey('parent-assignments-approved'),
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l.parentAssignments_approvedTitle,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textBody,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _Chevron(open: open, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarih karosu: gün + ay kısaltması; tarihsizde takvim ikonu.
class _DueTile extends StatelessWidget {
  const _DueTile({required this.item, required this.now});

  final ChildAssignmentItem item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final locale = AppLocalizations.of(context).localeName;
    final (Color bg, Color fg) = switch (childDueTone(item, now)) {
      ChildDueTone.overdue => (AppColors.errorText, AppColors.surface),
      ChildDueTone.soon => (AppColors.errorSurfaceStrong, AppColors.errorText),
      ChildDueTone.upcoming => (AppColors.primaryLight, AppColors.primary),
      ChildDueTone.neutral => (AppColors.divider, AppColors.textPrimary),
      ChildDueTone.undated => (AppColors.divider, AppColors.textBody),
    };
    final day = childDueLocalDay(item);
    return ExcludeSemantics(
      child: Container(
        width: 44,
        height: 48,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: day == null
            ? Icon(Icons.calendar_today_outlined, size: 20, color: fg)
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
                        fontSize: 17,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      localeUpper(
                        DateFormat('MMM', locale).format(day),
                        locale,
                      ),
                      style: TextStyle(
                        color: fg,
                        fontSize: 10,
                        height: 1.2,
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

class _ChipPill extends StatelessWidget {
  const _ChipPill({required this.chip, required this.item});

  final ChildAssignmentChip chip;
  final ChildAssignmentItem item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (String text, Color bg, Color fg) = switch (chip) {
      ChildAssignmentChip.revision => (
        l.parentAssignments_chipRevision,
        AppColors.warningSurfaceStrong,
        AppColors.warningText,
      ),
      ChildAssignmentChip.noFile => (
        l.parentAssignments_chipNoFile,
        AppColors.divider,
        AppColors.textBody,
      ),
      ChildAssignmentChip.approved => (
        l.parentAssignments_chipApproved,
        AppColors.successSurface,
        AppColors.successText,
      ),
      ChildAssignmentChip.score => (
        l.parentAssignments_chipScore(item.score ?? 0),
        AppColors.primary,
        AppColors.surface,
      ),
      ChildAssignmentChip.late => (
        l.parentAssignments_chipLate,
        AppColors.warningSurfaceStrong,
        AppColors.warningText,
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

/// Liste satırı + yerinde açılan ayrıntı.
/// Bu genişliğin altında göreli gün satırın sağında değil, başlığın altında.
/// 390 px telefonda kart 358 px'tir (sağda); 320 px telefonda 288 px (altta).
const double _inlineRelMinWidth = 330;

class _AssignmentRow extends StatelessWidget {
  const _AssignmentRow({
    required this.item,
    required this.now,
    required this.childName,
    required this.open,
    required this.muted,
    required this.onToggle,
  });

  final ChildAssignmentItem item;
  final DateTime now;
  final String childName;
  final bool open;
  final bool muted;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = l.localeName;
    final rel = childRowRelative(item, now);
    final (String relText, bool urgent) = switch (rel.kind) {
      ChildRelativeKind.none => ('', false),
      ChildRelativeKind.daysPast => (
        l.parentAssignments_relDaysPast(rel.days),
        true,
      ),
      ChildRelativeKind.today => (l.parentAssignments_relToday, true),
      ChildRelativeKind.tomorrow => (l.parentAssignments_relTomorrow, true),
      ChildRelativeKind.weekday => (
        DateFormat('EEEE', locale).format(rel.day!),
        false,
      ),
      ChildRelativeKind.daysLeft => (
        l.parentAssignments_relDaysLeft(rel.days),
        false,
      ),
      ChildRelativeKind.submittedOn => (_dayMonth(locale, rel.day!), false),
    };
    final chips = childAssignmentChips(item);
    final teacherLine = _teacherLine(item);
    // Büyük yazıda göreli gün başlığın altına iner; dar ekran ayrıca
    // LayoutBuilder ile denetlenir. Başlık sütunu tek kelimeye sıkışmaz.
    final largeText = MediaQuery.textScalerOf(context).scale(12) / 12 > 1.15;
    Widget relLabel({required bool inline}) => Text(
      relText,
      textAlign: inline ? TextAlign.right : TextAlign.left,
      style: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w700,
        color: urgent ? AppColors.errorText : AppColors.textBody,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          key: ValueKey<String>(item.id),
          button: true,
          expanded: open,
          child: InkWell(
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final stacked =
                      relText.isNotEmpty &&
                      (largeText || constraints.maxWidth < _inlineRelMinWidth);
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                    child: Row(
                      children: <Widget>[
                        _DueTile(item: item, now: now),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                item.title,
                                style: TextStyle(
                                  fontSize: 15,
                                  height: 20 / 15,
                                  fontWeight: FontWeight.w600,
                                  color: muted
                                      ? AppColors.textBody
                                      : AppColors.textPrimary,
                                ),
                              ),
                              if (teacherLine.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 2),
                                Text(
                                  teacherLine,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 18 / 13,
                                    color: AppColors.textBody,
                                  ),
                                ),
                              ],
                              if (stacked) ...<Widget>[
                                const SizedBox(height: 4),
                                relLabel(inline: false),
                              ],
                              if (chips.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: <Widget>[
                                    for (final c in chips)
                                      _ChipPill(chip: c, item: item),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (relText.isNotEmpty && !stacked) ...<Widget>[
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 88),
                            child: relLabel(inline: true),
                          ),
                        ],
                        const SizedBox(width: 4),
                        _Chevron(open: open),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        if (open) _AssignmentDetail(item: item, now: now, childName: childName),
      ],
    );
  }
}

class _AssignmentDetail extends StatelessWidget {
  const _AssignmentDetail({
    required this.item,
    required this.now,
    required this.childName,
  });

  final ChildAssignmentItem item;
  final DateTime now;
  final String childName;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = l.localeName;
    final band = childStatusBand(item, now);
    final dueText = band.dueDay == null ? null : _fullDay(locale, band.dueDay!);
    final (String title, String? sub, Color bg, Color fg) = switch (band.kind) {
      ChildBandKind.revision => (
        l.parentAssignments_bandRevision,
        dueText != null && band.days >= 0
            ? l.parentAssignments_bandRevisionSub(childName, dueText)
            : l.parentAssignments_bandRevisionSubNoDue(childName),
        AppColors.warningSurfaceStrong,
        AppColors.warningText,
      ),
      ChildBandKind.noDue => (
        l.parentAssignments_bandNoDue,
        l.parentAssignments_bandNoDueSub(childName),
        AppColors.divider,
        AppColors.textPrimary,
      ),
      ChildBandKind.overdue => (
        l.parentAssignments_bandOverdue(band.days),
        l.parentAssignments_bandOverdueSub(dueText ?? '', childName),
        AppColors.errorSurfaceStrong,
        AppColors.errorText,
      ),
      ChildBandKind.dueToday => (
        l.parentAssignments_bandToday,
        l.parentAssignments_notSubmitted(childName),
        AppColors.errorSurfaceStrong,
        AppColors.errorText,
      ),
      ChildBandKind.dueTomorrow => (
        l.parentAssignments_bandTomorrow,
        l.parentAssignments_bandTomorrowSub(dueText ?? '', childName),
        AppColors.errorSurfaceStrong,
        AppColors.errorText,
      ),
      ChildBandKind.dueLater => (
        l.parentAssignments_bandLater(dueText ?? ''),
        l.parentAssignments_bandLaterSub(band.days, childName),
        AppColors.divider,
        AppColors.textPrimary,
      ),
      ChildBandKind.submitted => (
        l.parentAssignments_bandSubmitted,
        band.at == null
            ? null
            : l.parentAssignments_bandSubmittedSub(_stamp(locale, band.at!)),
        AppColors.primaryLight,
        AppColors.headerPill,
      ),
      ChildBandKind.completedNoFile => (
        l.parentAssignments_bandCompleted,
        band.at == null
            ? null
            : l.parentAssignments_bandCompletedSub(_stamp(locale, band.at!)),
        AppColors.primaryLight,
        AppColors.headerPill,
      ),
      ChildBandKind.approved => (
        item.score == null
            ? l.parentAssignments_bandApproved
            : l.parentAssignments_bandApprovedScore(item.score!),
        _orNull(
          <String?>[
            _text(item.teacherName),
            band.at == null ? null : _dayMonth(locale, band.at!),
          ].whereType<String>().join(' · '),
        ),
        AppColors.successSurface,
        AppColors.successText,
      ),
    };
    final meta = <String>[
      l.parentAssignments_metaGiven(_dayMonth(locale, item.createdOnUtc)),
      if (item.dueDateUtc != null &&
          item.phase != ChildAssignmentPhase.todo &&
          item.phase != ChildAssignmentPhase.revision)
        l.parentAssignments_metaDue(_dayMonth(locale, item.dueDateUtc!)),
      if (item.submittedOnUtc != null &&
          (item.phase == ChildAssignmentPhase.revision ||
              item.phase == ChildAssignmentPhase.approved))
        l.parentAssignments_metaSubmitted(_stamp(locale, item.submittedOnUtc!)),
    ].join(' · ');
    final description = _text(item.description);
    final feedback =
        (item.phase == ChildAssignmentPhase.revision ||
            item.phase == ChildAssignmentPhase.approved)
        ? _text(item.teacherFeedback)
        : null;
    final teacher = _text(item.teacherName);
    return Padding(
      padding: const EdgeInsets.fromLTRB(70, 0, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                if (sub != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    style: TextStyle(fontSize: 13, height: 18 / 13, color: fg),
                  ),
                ],
              ],
            ),
          ),
          if (description != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              description,
              style: const TextStyle(
                fontSize: 14,
                height: 21 / 14,
                color: AppColors.textPrimary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            meta,
            style: const TextStyle(
              fontSize: 12.5,
              height: 17 / 12.5,
              color: AppColors.textBody,
            ),
          ),
          if (feedback != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: item.phase == ChildAssignmentPhase.revision
                    ? AppColors.warningSurfaceStrong
                    : AppColors.successSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    teacher == null
                        ? l.parentAssignments_feedbackTitle
                        : l.parentAssignments_feedbackTitleWho(teacher),
                    style: const TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textBody,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    feedback,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

String? _orNull(String s) => s.isEmpty ? null : s;
