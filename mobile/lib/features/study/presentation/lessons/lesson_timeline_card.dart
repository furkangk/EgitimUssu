import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/lessons/lessons_calendar_logic.dart';
import 'package:flutter/material.dart';

/// Ders noktası rengi (takvim noktası + çizelge noktası): kendi dersinde çakışma → `warning`,
/// öğretmen dersi → `primary`, kendi dersi → ders rengi.
Color lessonDotColor(CalendarOccurrence occ, LessonStatus status) {
  if (occ.isTeacher) return AppColors.primary;
  if (status == LessonStatus.conflict) return AppColors.warning;
  return SchedulingFormat.colorFromHex(occ.colorHex);
}

/// Derslerim (D3-A) zaman çizelgesi satırı — Çalışma sekmesinin Ç7 çizelgesiyle aynı dil:
/// solda saat sütunu (başlangıç kalın, bitiş soluk), renkli nokta + dikey çizgi, sağda
/// beyaz kart. Kartta sol renkli şerit YOK.
///
/// Öğretmen dersi: dokununca [onTap] (Ders Detayı), sağda chevron. Kendi dersi: dokununca
/// [onTap] (aç/kapa), sağda aşağı ok; [expanded] iken `Başla` / `Düzenle` / çöp düğmeleri
/// kartın içinde açılır. Durum hapları yalnız kendi derslerinde gösterilir.
class LessonTimelineCard extends StatelessWidget {
  const LessonTimelineCard({
    super.key,
    required this.occ,
    required this.status,
    required this.expanded,
    required this.isLast,
    this.onTap,
    this.onStart,
    this.onEdit,
    this.onDelete,
  });

  final CalendarOccurrence occ;
  final LessonStatus status;
  final bool expanded;
  final bool isLast;
  final VoidCallback? onTap;
  final VoidCallback? onStart;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  bool get _teacher => occ.isTeacher;
  bool get _conflict => !_teacher && status == LessonStatus.conflict;

  String get _title {
    final String topic = (occ.topic ?? '').trim();
    return topic.isEmpty ? occ.subject : '${occ.subject} · $topic';
  }

  String get _meta {
    if (_conflict) return 'Özel dersinle çakışıyor';
    final String summary = SchedulingFormat.recurrenceSummary(
      occ.recurrenceRule,
    );
    final String location = (occ.locationLabel ?? '').trim();
    return _teacher && location.isNotEmpty ? '$summary · $location' : summary;
  }

  @override
  Widget build(BuildContext context) {
    final Color dot = lessonDotColor(occ, status);
    // Çizgi kartın gerçek yüksekliğini izlesin diye Stack'te konumlanır
    // (IntrinsicHeight, kartın AnimatedSize açılımıyla çakışır).
    return Stack(
      children: <Widget>[
        if (!isLast)
          const Positioned(
            left: _timeWidth + _gap + 6,
            top: _dotTop + 12 + 6,
            bottom: 0,
            child: ExcludeSemantics(
              child: SizedBox(
                width: 2,
                child: ColoredBox(color: AppColors.border),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ExcludeSemantics(
              child: SizedBox(
                width: _timeWidth,
                child: Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          SchedulingFormat.hm(occ.startAtUtc),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                            fontFeatures: <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        Text(
                          SchedulingFormat.hm(occ.endAtUtc),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                            fontFeatures: <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: _gap),
            ExcludeSemantics(
              child: SizedBox(
                width: 14,
                child: Padding(
                  padding: const EdgeInsets.only(top: _dotTop),
                  child: Center(
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dot,
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: dot.withAlpha(0x26),
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                child: _card(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static const double _timeWidth = 44;
  static const double _gap = 10;
  static const double _dotTop = 18;

  Widget _card(BuildContext context) {
    final String time =
        '${SchedulingFormat.hm(occ.startAtUtc)}–${SchedulingFormat.hm(occ.endAtUtc)}';
    final Widget header = Semantics(
      button: true,
      expanded: _teacher ? null : expanded,
      label: _teacher
          ? '$_title, $time, öğretmen dersi, detayı aç'
          : '$_title, $time, kendi dersin',
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Row(
            children: <Widget>[
              Expanded(child: _texts()),
              const SizedBox(width: 8),
              if (_teacher)
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: AppColors.textSecondary,
                )
              else
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 22,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: _conflict ? AppColors.warningSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _conflict ? AppColors.warningBorder : AppColors.border,
        ),
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            header,
            if (!_teacher)
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: expanded ? _actions() : const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _texts() {
    final ({String label, Color bg, Color fg})? statusPill = _teacher
        ? null
        : switch (status) {
            LessonStatus.done => (
              label: 'Çalışıldı',
              bg: AppColors.successSurface,
              fg: AppColors.successText,
            ),
            LessonStatus.skipped => (
              label: 'Atlandı',
              bg: AppColors.divider,
              fg: AppColors.textBody,
            ),
            LessonStatus.conflict => (
              label: 'Çakışıyor',
              bg: AppColors.warningSurfaceStrong,
              fg: AppColors.warningText,
            ),
            LessonStatus.none => null,
          };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            _Pill(
              label: _teacher ? 'Öğretmen' : 'Kendi',
              bg: _teacher ? AppColors.primaryLight : AppColors.tealSurface,
              fg: _teacher ? AppColors.primary : AppColors.tealText,
            ),
            if (statusPill != null)
              _Pill(
                label: statusPill.label,
                bg: statusPill.bg,
                fg: statusPill.fg,
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          _title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            height: 20 / 15,
            fontWeight: FontWeight.w600,
            color: status == LessonStatus.skipped && !_teacher
                ? AppColors.textSecondary
                : AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _meta,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: FontWeight.w500,
            color: _conflict ? AppColors.warningText : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _actions() {
    final RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    const TextStyle label = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 12, 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: const Text('Başla', maxLines: 1),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.surface,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: shape,
                textStyle: label,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Düzenle', maxLines: 1),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryLight,
                foregroundColor: AppColors.primary,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: shape,
                textStyle: label,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Dersi sil',
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.errorSurfaceStrong,
              foregroundColor: AppColors.error,
              fixedSize: const Size(44, 44),
              minimumSize: const Size(44, 44),
              shape: shape,
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
