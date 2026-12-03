import 'package:egitim_ussu_mobile/features/parent/domain/child_assignment_item.dart';

/// Veli Ödevler VÖ1: panel yanıtındaki `assignmentItems` listesini eşler.
/// İptal / bilinmeyen durum ve okunamayan veriliş tarihi atlanır (sunucu iptali
/// zaten göndermez; bu savunma amaçlıdır).
List<ChildAssignmentItem> childAssignmentItemsFromJson(dynamic value) {
  final items = <ChildAssignmentItem>[];
  for (final v in value as List? ?? const []) {
    if (v is! Map<String, dynamic>) continue;
    final status = v['status'] as String? ?? '';
    final created = _date(v['createdOnUtc']);
    if (childAssignmentPhaseOf(status) == null || created == null) continue;
    items.add(
      ChildAssignmentItem(
        id: v['id'] as String? ?? '',
        title: v['title'] as String? ?? '',
        description: v['description'] as String?,
        teacherName: v['teacherName'] as String?,
        subject: v['subject'] as String?,
        createdOnUtc: created,
        dueDateUtc: _date(v['dueDateUtc']),
        status: status,
        submittedOnUtc: _date(v['submittedOnUtc']),
        isLate: v['isLate'] as bool? ?? false,
        score: (v['score'] as num?)?.toInt(),
        gradedOnUtc: _date(v['gradedOnUtc']),
        teacherFeedback: v['teacherFeedback'] as String?,
      ),
    );
  }
  return items;
}

DateTime? _date(dynamic value) =>
    value == null ? null : DateTime.tryParse(value.toString());
