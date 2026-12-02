import 'package:egitim_ussu_mobile/features/study/presentation/study_format.dart';

/// Net değerini yerel ondalık ayracıyla yazar (tr: "22,5" · en: "22.5").
String perfNet(String localeName, double value) {
  final String text = StudyFormat.net(value);
  return localeName.toLowerCase().startsWith('tr')
      ? text.replaceAll('.', ',')
      : text;
}

/// Net farkını işaretiyle yazar ("+3,5", "−1"); değişmemişse "0".
String perfSignedNet(String localeName, double diff) {
  if (diff == 0) return '0';
  final String sign = diff > 0 ? '+' : '−';
  return '$sign${perfNet(localeName, diff.abs())}';
}
