import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// AN3 kartlarının ortak zemini: beyaz, 1 px kenar, 16 yarıçap (PF1 ile aynı).
BoxDecoration analysisCardDecoration() => BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: AppColors.border),
);

/// Ortalama gibi ondalıklı sayılar: en fazla bir hane, yerel ayraçla
/// (tr: "5,1" · en: "5.1"); tam sayıda ondalık yazılmaz.
String analysisNumber(String localeName, double value) {
  final double rounded = (value * 10).round() / 10;
  final String text = rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toStringAsFixed(1);
  return localeName.toLowerCase().startsWith('tr')
      ? text.replaceAll('.', ',')
      : text;
}

/// "Kas" / "Nov".
String analysisMonthShort(String localeName, DateTime month) =>
    DateFormat('MMM', localeName).format(month);

/// "Kasım" / "November".
String analysisMonthLong(String localeName, DateTime month) =>
    DateFormat('MMMM', localeName).format(month);

/// Sütun etiketi: "23 Kas".
String analysisWeekShort(String localeName, DateTime monday) =>
    DateFormat('d MMM', localeName).format(monday);

/// Hafta aralığı: "23–29 Kasım" ya da ay değişiyorsa "26 Ekim–1 Kasım".
String analysisWeekRange(String localeName, DateTime monday) {
  final DateTime sunday = DateTime(monday.year, monday.month, monday.day + 6);
  if (sunday.month == monday.month) {
    return '${monday.day}–${sunday.day} ${analysisMonthLong(localeName, sunday)}';
  }
  return '${monday.day} ${analysisMonthLong(localeName, monday)}–'
      '${sunday.day} ${analysisMonthLong(localeName, sunday)}';
}

/// Küçük yuvarlak hap (fark / durum).
class AnalysisPill extends StatelessWidget {
  const AnalysisPill({
    super.key,
    required this.text,
    required this.background,
    required this.foreground,
    this.semanticsLabel,
  });

  final String text;
  final Color background;
  final Color foreground;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      // Hizalama verilmez: hap içeriği kadar geniş kalır (Wrap/Column içinde
      // satırı doldurmaz).
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        semanticsLabel: semanticsLabel,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
