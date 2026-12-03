import 'dart:ui' show PathMetric;

import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/children/children_logic.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/invite_code_field.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Çocuklarım ÇK1 bileşenleri (`/parent/children`). Tasarım: ana tuval
/// `ParentChildren.dc.html`.

String childName(BuildContext context, ChildLink link) {
  final name = link.childDisplayName?.trim() ?? '';
  return name.isNotEmpty ? name : AppLocalizations.of(context).finance_ogrenci;
}

String _dayMonth(BuildContext context, DateTime utc) => DateFormat(
  'd MMMM',
  Localizations.localeOf(context).toString(),
).format(utc.toLocal());

/// "4 sa 5 dk" / "2 sa" / "45 dk" / "0 dk".
String formatStudyDuration(AppLocalizations l, int totalMinutes) {
  final parts = splitMinutes(totalMinutes);
  if (parts.hours == 0) return l.parentChildren_minutes(parts.minutes);
  if (parts.minutes == 0) return l.parentChildren_hours(parts.hours);
  return l.parentChildren_hoursMinutes(parts.hours, parts.minutes);
}

const TextStyle _nameStyle = TextStyle(
  color: AppColors.textPrimary,
  fontSize: 17,
  fontWeight: FontWeight.w800,
);
const TextStyle _subStyle = TextStyle(
  color: AppColors.textSecondary,
  fontSize: 13,
  fontWeight: FontWeight.w500,
);

BoxDecoration _cardDecoration() => BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: AppColors.border),
  boxShadow: AppShadows.soft,
);

/// Onaylı çocuk kartı: avatar · ad · son ders · üç sayı. Dokununca detay.
class ChildSummaryCard extends StatelessWidget {
  const ChildSummaryCard({
    super.key,
    required this.link,
    required this.colorIndex,
    required this.onTap,
  });

  final ChildLink link;
  final int colorIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = childName(context, link);
    final progress = link.progress;
    final lastLesson = progress?.lastLessonCompletedAtUtc;
    return DecoratedBox(
      decoration: _cardDecoration(),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    ChildAvatar(name: name, colorIndex: colorIndex),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _nameStyle,
                          ),
                          if (progress != null) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              lastLesson == null
                                  ? l.parentChildren_noLesson
                                  : l.parentChildren_lastLesson(
                                      _dayMonth(context, lastLesson),
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _subStyle,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
                if (progress != null) ...<Widget>[
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: AppColors.divider),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: progress.isStudyShared
                            ? _Stat(
                                value: formatStudyDuration(
                                  l,
                                  progress.weeklyStudyMinutes,
                                ),
                                label: l.parentChildren_last7Days,
                              )
                            : _Stat(
                                value: l.parentChildren_notShared,
                                label: l.parentChildren_studyInfo,
                                muted: true,
                              ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(
                          value: '${progress.openAssignmentCount}',
                          label: l.parentChildren_openAssignments,
                          valueColor: progress.openAssignmentCount > 0
                              ? AppColors.warningText
                              : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Stat(
                          value: '${progress.completedLessonCount}',
                          label: l.parentChildren_completedLessons,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    this.valueColor,
    this.muted = false,
  });

  final String value, label;
  final Color? valueColor;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              color: muted
                  ? AppColors.textSecondary
                  : valueColor ?? AppColors.textPrimary,
              fontSize: muted ? 14 : 18,
              fontWeight: muted ? FontWeight.w600 : FontWeight.w800,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Öğrenci onayı bekleyen bağ: kesikli halkalı avatar + "Onay bekliyor".
/// Dokunulmaz; panel açmaz.
class PendingChildCard extends StatelessWidget {
  const PendingChildCard({super.key, required this.link});

  final ChildLink link;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = childName(context, link);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              _PendingAvatar(name: name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _nameStyle,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      constraints: const BoxConstraints(minHeight: 26),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningSurfaceStrong,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        l.parentChildren_pendingBadge,
                        style: const TextStyle(
                          color: AppColors.warningText,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l.parentChildren_pendingHelp(name),
            style: const TextStyle(
              color: AppColors.textBody,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l.parentChildren_requestedOn(
              _dayMonth(context, link.requestedOnUtc),
            ),
            style: _subStyle,
          ),
        ],
      ),
    );
  }
}

class _PendingAvatar extends StatelessWidget {
  const _PendingAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        painter: const _DashedCirclePainter(color: AppColors.amber),
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.warningSurface,
            shape: BoxShape.circle,
          ),
          child: Text(
            childInitial(name),
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              color: AppColors.warningText,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()..addOval((Offset.zero & size).deflate(1));
    const dash = 5.0;
    const gap = 4.0;
    for (final PathMetric metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// "Çocuk ekle / Davet koduyla bağlan" satırı → tam sayfa kod ekranı.
class AddChildRow extends StatelessWidget {
  const AddChildRow({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l.parentChildren_addTitle,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(l.parentChildren_addSubtitle, style: _subStyle),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reddedilen/kaldırılan bağlar: kapalı gelen, yerinde açılan bölüm.
/// Açık/kapalı durumu sayfada tutulur; yenileme bölümü kapatmaz.
class ChildHistorySection extends StatelessWidget {
  const ChildHistorySection({
    super.key,
    required this.links,
    required this.open,
    required this.onToggle,
  });

  final List<ChildLink> links;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              expanded: open,
              child: InkWell(
                onTap: onToggle,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: <Widget>[
                        // Spacer yok: metin + sayı satırın tamamını kullanır,
                        // başlık dar telefonlarda ikiye bölünmez.
                        Expanded(
                          child: Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  l.p21parent_history,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.tabBackground,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${links.length}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: const Icon(
                            Icons.expand_more_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (open)
              for (final link in links) ...<Widget>[
                const Divider(height: 1, color: AppColors.divider),
                _HistoryRow(link: link),
              ],
          ],
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.link});

  final ChildLink link;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = childName(context, link);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.tabBackground,
                shape: BoxShape.circle,
              ),
              child: Text(
                childInitial(name),
                textScaler: TextScaler.noScaling,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  link.status == 'Rejected'
                      ? l.parentChildren_rejected
                      : l.parentChildren_revoked,
                  style: _subStyle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Onaylı ya da bekleyen çocuk yokken sayfada açık gelen kod formu.
class EmptyAddChildCard extends StatelessWidget {
  const EmptyAddChildCard({
    super.key,
    required this.formKey,
    required this.controller,
    required this.busy,
    required this.onSubmit,
    this.error,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController controller;
  final bool busy;
  final VoidCallback onSubmit;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(l.parentChildren_emptyTitle, style: _nameStyle),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l.parentChildren_addIntro,
            style: const TextStyle(
              color: AppColors.textBody,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Form(
            key: formKey,
            child: InviteCodeField(controller: controller, enabled: !busy),
          ),
          if (error != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(error!, style: const TextStyle(color: AppColors.error)),
          ],
          const SizedBox(height: 8),
          Text(l.parentChildren_addHint, style: _subStyle),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : onSubmit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.surface,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(l.p21parent_claim),
          ),
        ],
      ),
    );
  }
}
