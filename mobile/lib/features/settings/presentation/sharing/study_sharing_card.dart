import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/settings/domain/settings_contracts.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/sharing/sharing_consent_sheet.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/sharing/study_sharing_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_switch.dart';
import 'package:flutter/material.dart';

/// Öğrenciye bağlı onaylı veli ve öğretmen adları (kartın alt satırı için).
class SharingPeople {
  const SharingPeople({required this.parentNames, required this.teacherNames});

  static const empty = SharingPeople(parentNames: [], teacherNames: []);

  final List<String> parentNames;
  final List<String> teacherNames;
}

/// Onaylı veli bağlantıları + öğrencinin öğretmenleri. Bir kaynak hata verirse
/// o liste boş kalır; anahtarlar yine çalışır.
Future<SharingPeople> loadSharingPeople(String studentId) async {
  var parents = <String>[];
  var teachers = <String>[];
  try {
    final links = await injector<ParentRepository>().listStudentLinks(studentId);
    parents = [
      for (final link in links)
        if (link.isApproved && (link.parentDisplayName ?? '').trim().isNotEmpty)
          link.parentDisplayName!.trim(),
    ];
  } catch (_) {}
  try {
    final rows = await injector<MessagingRepository>().listStudentTeachers(
      studentId,
    );
    teachers = [
      for (final row in rows)
        if ((row.displayName ?? '').trim().isNotEmpty) row.displayName!.trim(),
    ];
  } catch (_) {}
  return SharingPeople(parentNames: parents, teacherNames: teachers);
}

/// "Kimler görebilir?" kartı: veli ve öğretmenler için ikişer anahtar. Hedefler
/// ve Gizlilik sayfalarında aynıdır. Kişinin ilk anahtarı açılırken rıza sayfası
/// açar; diğer değişiklikler anında [onChanged] ile iletilir.
class StudySharingCard extends StatefulWidget {
  const StudySharingCard({
    super.key,
    required this.value,
    required this.busy,
    required this.people,
    required this.onChanged,
    required this.onToast,
    this.hint,
    this.closeLocation,
  });

  final StudySharingChoice value;
  final bool busy;
  final SharingPeople people;
  /// Kaydı yapar; yalnız kayıt başarılıysa `true` döner (bildirim buna bağlıdır).
  final Future<bool> Function(StudySharingChoice choice) onChanged;
  final void Function(String message) onToast;

  /// Kart başlığı altındaki açıklama; verilmezse "Anahtarı değiştirdiğinde hemen kaydedilir."
  final String? hint;

  /// Rıza sayfasındaki "…buradan ya da {konum} kapatabilirsin" konumu; varsayılan Gizlilik ayarları.
  final String? closeLocation;

  @override
  State<StudySharingCard> createState() => _StudySharingCardState();
}

class _StudySharingCardState extends State<StudySharingCard> {
  StudySharingChoice get value => widget.value;
  bool get busy => widget.busy;
  SharingPeople get people => widget.people;
  String? get hint => widget.hint;
  String? get closeLocation => widget.closeLocation;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                l.sharing_title,
                style: const TextStyle(
                  fontSize: 16,
                  height: 22 / 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              hint ?? l.sharing_hint,
              style: const TextStyle(
                fontSize: 12,
                height: 16 / 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
            _header(l, parent: true),
            _row(
              context,
              SharingSwitch.studyParent,
              'sharing-parent-study',
              l.sharing_study,
              l.sharing_studyHint,
              divider: true,
            ),
            _row(
              context,
              SharingSwitch.testsParent,
              'sharing-parent-tests',
              l.sharing_tests,
              l.sharing_testsHint,
            ),
            const Divider(height: 7, thickness: 1, color: AppColors.border),
            _header(l, parent: false),
            _row(
              context,
              SharingSwitch.studyTeacher,
              'sharing-teacher-study',
              l.sharing_study,
              l.sharing_studyHint,
              divider: true,
            ),
            _row(
              context,
              SharingSwitch.testsTeacher,
              'sharing-teacher-tests',
              l.sharing_tests,
              l.sharing_testsHint,
            ),
          ],
        ),
      ),
    );
  }

  String _status(AppLocalizations l, bool study, bool tests) => study && tests
      ? l.sharing_statusBoth
      : study
      ? l.sharing_statusStudy
      : tests
      ? l.sharing_statusTests
      : l.sharing_statusNone;

  Widget _header(AppLocalizations l, {required bool parent}) {
    final names = parent ? people.parentNames : people.teacherNames;
    final status = parent
        ? _status(l, value.studyParent, value.testsParent)
        : _status(l, value.studyTeacher, value.testsTeacher);
    final who = parent
        ? (names.isEmpty
              ? l.sharing_noParent
              : names.length == 1
              ? names.first
              : l.sharing_parentCount(names.length))
        : (names.isEmpty
              ? l.sharing_noTeacher
              : l.sharing_teacherCount(names.length));
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: MergeSemantics(
        child: Row(
          children: [
            SizedBox(width: 48, child: _avatars(names, parent)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    parent ? l.sharing_parent : l.sharing_teachers,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 20 / 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '$who · $status',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatars(List<String> names, bool parent) {
    final bg = parent ? const Color(0xFFFFF3E0) : AppColors.primaryLight;
    final fg = parent ? const Color(0xFF8A5200) : AppColors.primary;
    Widget circle(String text, double size, double fontSize) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surface, width: 2),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
    if (names.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: circle('·', 40, 14),
      );
    }
    if (parent || names.length == 1) {
      return Align(
        alignment: Alignment.centerLeft,
        child: circle(_initials(names.first), 40, 14),
      );
    }
    return SizedBox(
      height: 40,
      child: Stack(
        children: [
          Positioned(left: 0, top: 4, child: circle(_initials(names[0]), 32, 11)),
          Positioned(left: 16, top: 4, child: circle(_initials(names[1]), 32, 11)),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    SharingSwitch sw,
    String keyName,
    String title,
    String subtitle, {
    bool divider = false,
  }) {
    final on = sw.valueIn(value);
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      decoration: BoxDecoration(
        border: divider
            ? const Border(bottom: BorderSide(color: AppColors.divider))
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppSwitch(
            key: ValueKey(keyName),
            on: on,
            label: title,
            enabled: !busy,
            onTap: () => _toggle(context, sw),
          ),
        ],
      ),
    );
  }

  Future<void> _toggle(BuildContext context, SharingSwitch sw) async {
    final l = AppLocalizations.of(context);
    final result = toggleSharing(value, sw);
    if (result.needsConsent) {
      final parent = sw.audience == SharingAudience.parent;
      final names = parent ? people.parentNames : people.teacherNames;
      final who = _who(l, names, parent);
      final body = l.sharing_consentBody(
        who,
        closeLocation ?? l.sharing_locPrivacy,
      );
      final what =
          (sw == SharingSwitch.studyParent || sw == SharingSwitch.studyTeacher)
          ? l.sharing_study
          : l.sharing_tests;
      final ok = await showSharingConsentSheet(
        context,
        audience: sw.audience,
        what: what,
        body: body,
      );
      // Onay sayfası açıkken değer değişmiş olabilir: güncel değere uygula.
      if (!ok || !mounted) return;
      final saved = await widget.onChanged(sw.setIn(widget.value, true));
      if (!mounted) return;
      if (saved) widget.onToast(l.sharing_toastOpened);
      return;
    }
    final saved = await widget.onChanged(result.next);
    if (!mounted || !saved) return;
    final closed = result.closedAudience;
    widget.onToast(
      closed == null
          ? l.sharing_toastUpdated
          : closed == SharingAudience.parent
          ? l.sharing_toastParentClosed
          : l.sharing_toastTeacherClosed,
    );
  }

  /// "Ayşe Yılmaz'ın veli ekranında" / "velinin ekranında" gibi sahiplik öbeği.
  String _who(AppLocalizations l, List<String> names, bool parent) {
    if (names.isEmpty) {
      return parent ? l.sharing_whoParentUnknown : l.sharing_whoTeacherUnknown;
    }
    final joined = names.length == 1
        ? names.first
        : '${names.take(names.length - 1).join(', ')} ${l.sharing_and} ${names.last}';
    final owner = l.localeName.startsWith('tr')
        ? turkishGenitive(joined)
        : "$joined's";
    return parent
        ? l.sharing_whoParentNamed(owner)
        : l.sharing_whoTeacherNamed(owner);
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final list = parts.toList();
  if (list.isEmpty) return '·';
  if (list.length == 1) return list.first.substring(0, 1).toUpperCase();
  return (list.first.substring(0, 1) + list.last.substring(0, 1)).toUpperCase();
}

/// Türkçe tamlayan eki ('ın/in/un/ün, nın/nin/nun/nün) — ünlü uyumuna göre, kesme işaretiyle.
String turkishGenitive(String name) {
  const vowels = 'aıoueiöü';
  final lower = name.toLowerCase().replaceAll('I', 'ı').replaceAll('İ', 'i');
  String? last;
  for (final ch in lower.split('')) {
    if (vowels.contains(ch)) last = ch;
  }
  if (last == null) return "$name'ın";
  final suffix = switch (last) {
    'a' || 'ı' => 'ın',
    'e' || 'i' => 'in',
    'o' || 'u' => 'un',
    _ => 'ün',
  };
  final endsWithVowel = vowels.contains(lower[lower.length - 1]);
  return "$name'${endsWithVowel ? 'n' : ''}$suffix";
}
