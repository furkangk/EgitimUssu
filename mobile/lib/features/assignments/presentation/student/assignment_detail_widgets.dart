import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_logic.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_widgets.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// ÖDD1 (2026-12-02): Öğrenci ödev detayının görsel parçaları — adım yolu, durum
/// satırı, öğretmen notu, katlanır "Teslimlerin", dosya paneli ve 52px işlem düğmesi.

/// "2 Aralık" (yerel).
String dayMonthOf(DateTime local) => SchedulingFormat.dayHeader(
  local,
).replaceFirst(' ${SchedulingFormat.weekdayLong(local)}', '');

/// "Ayşe Kaya" → "AK"; ad yoksa `null` (avatar kişi ikonu gösterir).
String? initialsOf(String? name) {
  final words = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .take(2)
      .toList();
  if (words.isEmpty) return null;
  return trUpper(words.map((w) => w.characters.first).join());
}

Color _toneColor(AssignmentStepTone tone) => switch (tone) {
  AssignmentStepTone.primary => AppColors.primary,
  AssignmentStepTone.urgent => AppColors.errorText,
  AssignmentStepTone.revision => AppColors.warningText,
  AssignmentStepTone.reviewing => AppColors.infoText,
  AssignmentStepTone.approved => AppColors.successText,
};

/// Teslim et (Düzeltme) → Öğretmen bakıyor → Onaylandı.
class AssignmentStepTrackView extends StatelessWidget {
  const AssignmentStepTrackView({super.key, required this.track});

  final AssignmentStepTrack track;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final approved = track.tone == AssignmentStepTone.approved;
    final doneFg = approved ? AppColors.successText : AppColors.primary;
    final doneBg = approved ? AppColors.successSurface : AppColors.primaryLight;
    final tone = _toneColor(track.tone);
    final labels = <String>[
      track.firstIsRevision
          ? l.myAssignments_stepRevision
          : l.myAssignments_stepSubmit,
      l.myAssignments_stepReviewing,
      l.myAssignments_stepApproved,
    ];
    const aligns = <TextAlign>[
      TextAlign.left,
      TextAlign.center,
      TextAlign.right,
    ];
    String word(AssignmentStepState s) => switch (s) {
      AssignmentStepState.done => l.myAssignments_stepDone,
      AssignmentStepState.current => l.myAssignments_stepCurrent,
      AssignmentStepState.upcoming => l.myAssignments_stepUpcoming,
    };
    Color labelColor(AssignmentStepState s) => switch (s) {
      AssignmentStepState.done => AppColors.textBody,
      AssignmentStepState.current => tone,
      AssignmentStepState.upcoming => AppColors.navInactive,
    };

    return Semantics(
      container: true,
      label: l.myAssignments_stepsLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ExcludeSemantics(
            child: Row(
              children: <Widget>[
                for (var i = 0; i < 3; i++) ...<Widget>[
                  if (i > 0)
                    Expanded(
                      child: Container(
                        height: 2,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: track.states[i] == AssignmentStepState.upcoming
                              ? AppColors.border
                              : doneFg,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  _StepDot(
                    number: i + 1,
                    state: track.states[i],
                    tone: tone,
                    doneFg: doneFg,
                    doneBg: doneBg,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var i = 0; i < 3; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Semantics(
                    label: '${labels[i]}, ${word(track.states[i])}',
                    excludeSemantics: true,
                    child: Text(
                      labels[i],
                      textAlign: aligns[i],
                      style: TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        fontWeight: FontWeight.w700,
                        color: labelColor(track.states[i]),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.number,
    required this.state,
    required this.tone,
    required this.doneFg,
    required this.doneBg,
  });

  final int number;
  final AssignmentStepState state;
  final Color tone;
  final Color doneFg;
  final Color doneBg;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color fg) = switch (state) {
      AssignmentStepState.done => (doneBg, doneBg, doneFg),
      AssignmentStepState.current => (tone, tone, AppColors.surface),
      AssignmentStepState.upcoming => (
        AppColors.surface,
        AppColors.dashedBorder,
        AppColors.navInactive,
      ),
    };
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 2),
      ),
      child: state == AssignmentStepState.done
          ? Icon(Icons.check_rounded, size: 15, color: fg)
          : Text(
              '$number',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
    );
  }
}

/// Durum başlığı + alt metni; onaylı ve puanlıysa sağda puan karosu.
class AssignmentStatusLine extends StatelessWidget {
  const AssignmentStatusLine({
    super.key,
    required this.item,
    required this.now,
    required this.teacherName,
  });

  final AssignmentItem item;
  final DateTime now;
  final String teacherName;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final band = statusBand(item, now);
    final due = band.dueDay;
    final at = band.at;
    final (Color color, String head, String sub) = switch (band.kind) {
      StatusBandKind.revision => (
        AppColors.warningText,
        l.myAssignments_bandRevision,
        due == null
            ? l.myAssignments_bandRevisionSubNoDue
            : l.myAssignments_bandRevisionSub(dayHeaderOf(due)),
      ),
      StatusBandKind.noDue => (
        AppColors.primary,
        l.myAssignments_bandNoDue,
        l.myAssignments_bandNoDueSub,
      ),
      StatusBandKind.overdue => (
        AppColors.errorText,
        l.myAssignments_bandOverdue(band.days),
        l.myAssignments_bandOverdueSub(dayHeaderOf(due!)),
      ),
      StatusBandKind.dueToday => (
        AppColors.errorText,
        l.myAssignments_bandToday,
        l.myAssignments_bandTodaySub,
      ),
      StatusBandKind.dueTomorrow => (
        AppColors.errorText,
        l.myAssignments_bandTomorrow,
        l.myAssignments_bandEndOfDay(dayHeaderOf(due!)),
      ),
      StatusBandKind.dueLater => (
        AppColors.primary,
        l.myAssignments_bandLater(dayMonthOf(due!)),
        l.myAssignments_bandLaterSub(
          SchedulingFormat.weekdayLong(due),
          band.days,
        ),
      ),
      StatusBandKind.submitted => (
        AppColors.infoText,
        l.myAssignments_statusReviewing,
        at == null
            ? ''
            : l.myAssignments_statusSubmittedSub(stampOf(at), teacherName),
      ),
      StatusBandKind.completedNoFile => (
        AppColors.infoText,
        l.myAssignments_statusReviewing,
        at == null ? '' : l.myAssignments_statusCompletedSub(stampOf(at)),
      ),
      StatusBandKind.approved => (
        AppColors.successText,
        l.myAssignments_bandApproved,
        at == null ? teacherName : '$teacherName · ${stampOf(at)}',
      ),
      StatusBandKind.cancelled => (
        AppColors.textBody,
        l.myAssignments_bandCancelled,
        l.myAssignments_bandCancelledSub,
      ),
    };
    final score = item.status == 'Approved' ? item.score : null;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  head,
                  style: TextStyle(
                    fontSize: 18,
                    height: 24 / 18,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                if (sub.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    sub,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 20 / 13.5,
                      color: AppColors.textBody,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (score != null) ...<Widget>[
            const SizedBox(width: 12),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.successSurface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    '$score',
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 22,
                      height: 24 / 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.successText,
                    ),
                  ),
                  Text(
                    l.myAssignments_scoreUnit,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.successText,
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

/// "{öğretmen} düzeltme istedi" / "{öğretmen} onayladı" + alıntı.
class AssignmentTeacherNote extends StatelessWidget {
  const AssignmentTeacherNote({
    super.key,
    required this.note,
    required this.teacherName,
    this.initials,
  });

  final TeacherNote note;
  final String teacherName;

  /// Avatar harfleri; `null` → kişi ikonu.
  final String? initials;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final revision = note.kind == TeacherNoteKind.revision;
    final bg = revision
        ? AppColors.warningSurfaceStrong
        : AppColors.successSurface;
    final fg = revision ? AppColors.warningText : AppColors.successText;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: initials == null
                  ? const Icon(
                      Icons.person_outline_rounded,
                      size: 18,
                      color: AppColors.primary,
                    )
                  : Text(
                      initials!,
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  revision
                      ? l.myAssignments_evRevision(teacherName)
                      : l.myAssignments_noteApproved(teacherName),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 17 / 12.5,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  note.text,
                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 21 / 14.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Katlanır "Teslimlerin": en yeni teslim üstte; son olmayan sürümün notu satırda.
class AssignmentHistoryCard extends StatelessWidget {
  const AssignmentHistoryCard({
    super.key,
    required this.versions,
    required this.open,
    required this.onToggle,
    required this.onOpen,
  });

  final List<AssignmentSubmissionVersion> versions;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<AssignmentSubmissionVersion> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AssignmentBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            container: true,
            button: true,
            expanded: open,
            child: InkWell(
              key: const Key('assignment-history'),
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 14, 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l.myAssignments_history,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        constraints: const BoxConstraints(minWidth: 22),
                        height: 22,
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.divider,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${versions.length}',
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textBody,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedRotation(
                        turns: open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: const Icon(
                          Icons.expand_more_rounded,
                          size: 22,
                          color: AppColors.navInactive,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (open)
            for (var k = versions.length - 1; k >= 0; k--)
              _HistoryRow(
                version: versions[k],
                feedback: versionFeedback(versions, k),
                onOpen: onOpen,
              ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.version,
    required this.feedback,
    required this.onOpen,
  });

  final AssignmentSubmissionVersion version;
  final String? feedback;
  final ValueChanged<AssignmentSubmissionVersion> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = version;
    final size = v.sizeBytes;
    final main = v.hasFile
        ? '${v.fileName ?? l.myAssignments_evSubmission(v.number)}'
              '${size == null ? '' : ' · ${formatFileSize(size)}'}'
        : l.myAssignments_historyNoFile;
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.navBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${v.number}.',
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textBody,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      main,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          stampOf(v.submittedOnUtc),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textBody,
                          ),
                        ),
                        if (v.isLate)
                          const AssignmentChipPill(
                            chip: AssignmentChip.late,
                            item: AssignmentItem(title: '', description: ''),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (v.hasFile)
                IconButton(
                  tooltip: l.myAssignments_download(
                    v.fileName ?? l.myAssignments_evSubmission(v.number),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  onPressed: () => onOpen(v),
                  icon: const Icon(
                    Icons.download_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
          if (feedback != null) ...<Widget>[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 48, right: 6),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warningSurfaceStrong,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: '${l.myAssignments_historyRevision} ',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.warningText,
                        ),
                      ),
                      TextSpan(text: feedback),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 19 / 13.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Seçilen teslim dosyası: ad, boyut, uyarı, Vazgeç / Teslim et.
class AssignmentFilePanel extends StatelessWidget {
  const AssignmentFilePanel({
    super.key,
    required this.name,
    required this.sizeBytes,
    required this.late,
    required this.busy,
    required this.onCancel,
    required this.onSubmit,
  });

  final String name;
  final int sizeBytes;
  final bool late;
  final bool busy;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  bool get _tooLarge => sizeBytes > kMaxSubmissionBytes;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.insert_drive_file_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      l.myAssignments_fileLimit(formatFileSize(sizeBytes)),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textBody,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_tooLarge) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            l.myAssignments_fileTooLarge,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.errorText,
            ),
          ),
        ] else if (late) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            l.myAssignments_lateWarning,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.warningText,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            AssignmentBarButton(
              key: const Key('assignment-file-cancel'),
              label: l.myAssignments_cancel,
              outlined: true,
              onTap: busy ? null : onCancel,
            ),
            const SizedBox(width: 10),
            AssignmentBarButton(
              key: const Key('assignment-file-submit'),
              label: l.myAssignments_submit,
              busy: busy,
              onTap: (busy || _tooLarge) ? null : onSubmit,
            ),
          ],
        ),
      ],
    );
  }
}

/// 52px işlem düğmesi: dolu lacivert ya da beyaz çerçeveli. [expand] doğruysa
/// satırda `Expanded(flex: flex)` olarak yer kaplar.
class AssignmentBarButton extends StatelessWidget {
  const AssignmentBarButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.outlined = false,
    this.expand = true,
    this.flex = 1,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool outlined;
  final bool expand;
  final int flex;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? AppColors.primary : AppColors.surface;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final child = busy
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
    final button = outlined
        ? OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.border),
              shape: shape,
            ),
            child: child,
          )
        : FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.surface,
              shape: shape,
            ),
            child: child,
          );
    return expand ? Expanded(flex: flex, child: button) : button;
  }
}
