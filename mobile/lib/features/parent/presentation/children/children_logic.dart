import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';

/// Çocuklarım ÇK1: bağları ekrandaki üç bölüme ayırır (sıra korunur).
class ChildGroups {
  const ChildGroups({
    required this.linked,
    required this.pending,
    required this.history,
  });

  /// Onaylı bağlar — tam kart, dokununca çocuk detayı.
  final List<ChildLink> linked;

  /// Öğrenci onayı bekleyen bağlar.
  final List<ChildLink> pending;

  /// Reddedilen ya da kaldırılan bağlar — katlanır "Geçmiş bağlantılar".
  final List<ChildLink> history;

  /// Onaylı ya da bekleyen çocuk yoksa ekran kod formunu yerinde açar.
  bool get isEmpty => linked.isEmpty && pending.isEmpty;
}

ChildGroups groupChildLinks(List<ChildLink> links) => ChildGroups(
  linked: links.where((c) => c.isApproved).toList(),
  pending: links.where((c) => c.isPending).toList(),
  history: links.where((c) => !c.isApproved && !c.isPending).toList(),
);

/// Dakikayı saat + dakikaya böler; negatif değer 0 sayılır.
({int hours, int minutes}) splitMinutes(int total) {
  final safe = total < 0 ? 0 : total;
  return (hours: safe ~/ 60, minutes: safe % 60);
}
