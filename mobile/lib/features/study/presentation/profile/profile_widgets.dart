import 'dart:ui' show PathMetric;

import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/profile/profile_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/teacher_widgets.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Profil PR2 (2026-12-02) gövde parçaları: hedef kartı, kişiler kartı,
/// ayar karoları ve çıkış satırı.

const TextStyle _rowLabel = TextStyle(
  fontSize: 15,
  height: 20 / 15,
  fontWeight: FontWeight.w600,
  color: AppColors.textPrimary,
);

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child, this.shadow = false});

  final Widget child;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: shadow ? AppShadows.soft : null,
      ),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        child: child,
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.tone, required this.ink});

  final IconData icon;
  final Color tone;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: tone,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: ink),
      ),
    );
  }
}

const Widget _chevron = ExcludeSemantics(
  child: Icon(
    Icons.chevron_right_rounded,
    size: 22,
    color: AppColors.textMuted,
  ),
);

String _initials(String name) {
  final List<String> parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((String p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

/// Baş harf (boş adda "?").
String profileInitials(String name) => _initials(name);

// ---------------------------------------------------------------------------
// Hedef kartı

/// Hedef sınav karosu + hedef + seri sayıları + rozet satırı.
class ProfileGoalCard extends StatelessWidget {
  const ProfileGoalCard({
    super.key,
    required this.examLabel,
    required this.goalState,
    required this.goal,
    required this.streak,
    required this.badgesEarned,
    required this.badgesTotal,
    required this.onEdit,
    required this.onBadges,
  });

  /// Karodaki kısa sınav adı; seçilmemişse `null`.
  final String? examLabel;
  final ProfileGoalState goalState;
  final String? goal;
  final StudyStreak streak;
  final int badgesEarned;
  final int badgesTotal;
  final VoidCallback onEdit;
  final VoidCallback onBadges;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final String goalText = switch (goalState) {
      ProfileGoalState.complete ||
      ProfileGoalState.goalOnly => (goal ?? '').trim(),
      ProfileGoalState.examOnly => l.profile_goalAdd,
      ProfileGoalState.empty => l.profile_goalAddBoth,
    };
    final String? exam = examLabel;
    return _CardShell(
      shadow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 10, 14),
            child: Row(
              children: <Widget>[
                Semantics(
                  label: exam,
                  excludeSemantics: true,
                  child: Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: exam == null
                          ? AppColors.tabBackground
                          : AppColors.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        exam ?? '?',
                        maxLines: 1,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: exam == null
                              ? AppColors.textSecondary
                              : AppColors.surface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          exam == null
                              ? l.profile_examNotSet
                              : l.profile_goalCaption,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          goalText,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 22 / 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: l.profile_editGoal,
                  onTap: onEdit,
                  excludeSemantics: true,
                  child: Material(
                    color: AppColors.tabBackground,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      key: const Key('profile-edit'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: onEdit,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.edit_outlined,
                          size: 19,
                          color: AppColors.textBody,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.divider),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _StatCell(
                    value: l.profile_days(streak.currentStreakDays),
                    label: l.profile_streak,
                    flame: true,
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.divider,
                ),
                Expanded(
                  child: _StatCell(
                    value: l.profile_days(streak.longestStreakDays),
                    label: l.profile_bestStreak,
                  ),
                ),
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: AppColors.divider,
                ),
                Expanded(
                  child: _StatCell(
                    value: '${streak.totalStudyDays}',
                    label: l.profile_studyDays,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.divider),
          InkWell(
            onTap: onBadges,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                child: Row(
                  children: <Widget>[
                    const _IconTile(
                      icon: Icons.military_tech_outlined,
                      tone: AppColors.warningSurfaceStrong,
                      ink: AppColors.warningText,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            l.profile_badgesEarned(badgesEarned, badgesTotal),
                            style: const TextStyle(
                              fontSize: 14,
                              height: 18 / 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 7),
                          ExcludeSemantics(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: profileBadgeRatio(
                                  badgesEarned,
                                  badgesTotal,
                                ),
                                minHeight: 6,
                                backgroundColor: AppColors.divider,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.amber,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _chevron,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.value,
    required this.label,
    this.flame = false,
  });

  final String value;
  final String label;
  final bool flame;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (flame) ...<Widget>[
                  const ExcludeSemantics(
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      size: 17,
                      color: AppColors.warningText,
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      height: 22 / 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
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
    );
  }
}

// ---------------------------------------------------------------------------
// Kişiler kartı

/// Öğretmen/veli şeridi + Mesajlar satırı.
///
/// [people] `null` ise (öğretmenler ya da veliler okunamadı) kişi gösterilmez ve
/// yanlış bir "kimse yok" boş durumu da çizilmez; şeritte yalnız "+ Ekle" kalır,
/// böylece öğretmen ekleme ve veli daveti yine açılabilir.
class ProfilePeopleCard extends StatelessWidget {
  const ProfilePeopleCard({
    super.key,
    required this.people,
    required this.unread,
    required this.onPerson,
    required this.onAdd,
    required this.onAddTeacher,
    required this.onInviteParent,
    required this.onMessages,
  });

  final List<ProfilePerson>? people;
  final int unread;
  final ValueChanged<ProfilePerson> onPerson;
  final VoidCallback onAdd;
  final VoidCallback onAddTeacher;
  final VoidCallback onInviteParent;
  final VoidCallback onMessages;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final List<ProfilePerson>? list = people;
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (list == null || list.isNotEmpty) ...<Widget>[
            // Yükseklik içerikten gelir: büyük yazı boyutunda ad/rol satırları
            // sabit bir şeride sıkışmaz.
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final ProfilePerson person
                      in list ?? const <ProfilePerson>[]) ...<Widget>[
                    _PersonButton(
                      person: person,
                      onTap: () => onPerson(person),
                    ),
                    const SizedBox(width: 4),
                  ],
                  _AddPersonButton(onTap: onAdd),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.divider),
          ],
          if (list != null && list.isEmpty) ...<Widget>[
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l.profile_peopleEmpty,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textBody,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: TimerDashedButton(
                          label: l.profile_addTeacher,
                          onTap: onAddTeacher,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TimerDashedButton(
                          label: l.profile_inviteParent,
                          onTap: onInviteParent,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.divider),
          ],
          InkWell(
            onTap: onMessages,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                child: Row(
                  children: <Widget>[
                    const _IconTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      tone: AppColors.primaryLight,
                      ink: AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(l.profile_messages, style: _rowLabel)),
                    if (unread > 0) ...<Widget>[
                      Container(
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 9),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          l.profile_unread(unread),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.surface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    _chevron,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonButton extends StatelessWidget {
  const _PersonButton({required this.person, required this.onTap});

  final ProfilePerson person;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final bool isTeacher = person.kind == ProfilePersonKind.teacher;
    final bool pending = person.kind == ProfilePersonKind.pendingParent;
    final String fallback = isTeacher
        ? l.profile_teacherFallback
        : l.profile_parentFallback;
    final String fullName = person.fullName.isEmpty
        ? fallback
        : person.fullName;
    final String shortName = person.shortName.isEmpty
        ? fallback
        : person.shortName;
    final String subject = person.teacher?.profile?.subject.trim() ?? '';
    final String role = switch (person.kind) {
      ProfilePersonKind.teacher =>
        subject.isEmpty ? l.profile_teacherFallback : subject,
      ProfilePersonKind.parent => l.profile_parentRole,
      ProfilePersonKind.pendingParent => l.profile_pending,
    };

    final Widget avatar;
    if (isTeacher) {
      avatar = TeacherAvatar(
        teacherUserId: person.teacher!.teacherUserId,
        name: fullName,
        photoUrl: person.teacher!.profile?.profilePhotoUrl,
        size: 52,
      );
    } else {
      avatar = ExcludeSemantics(
        child: SizedBox(
          width: 52,
          height: 52,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: pending ? AppColors.surface : AppColors.tabBackground,
                  shape: BoxShape.circle,
                  border: pending
                      ? Border.all(color: AppColors.amber, width: 2)
                      : null,
                ),
                child: Text(
                  _initials(person.fullName),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: pending ? AppColors.warningText : AppColors.textBody,
                  ),
                ),
              ),
              if (pending)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: AppColors.amber,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      label: l.profile_personSemantics(fullName, role),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 70,
          child: Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 4),
            child: Column(
              children: <Widget>[
                avatar,
                const SizedBox(height: 6),
                Text(
                  shortName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 15 / 11,
                    fontWeight: FontWeight.w600,
                    color: pending
                        ? AppColors.warningText
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddPersonButton extends StatelessWidget {
  const _AddPersonButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l.profile_addSemantics,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        key: const Key('profile-add-person'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 70,
          child: Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 4),
            child: Column(
              children: <Widget>[
                const SizedBox(
                  width: 52,
                  height: 52,
                  child: CustomPaint(
                    painter: _DashedCirclePainter(color: AppColors.skyDashed),
                    child: Icon(
                      Icons.add_rounded,
                      size: 22,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l.profile_add,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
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
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final Path path = Path()..addOval((Offset.zero & size).deflate(1.5));
    const double dash = 5;
    const double gap = 4;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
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

// ---------------------------------------------------------------------------
// Ayar karoları ve çıkış

/// 2×2 ayar karoları: Üyeliğim · Bildirimler · Gizlilik · Hesap.
class ProfileSettingsGrid extends StatelessWidget {
  const ProfileSettingsGrid({
    super.key,
    required this.isPlus,
    required this.onMembership,
    required this.onNotifications,
    required this.onPrivacy,
    required this.onAccount,
  });

  /// Üyelik biliniyorsa Plus mu; bilinmiyorsa `null`.
  final bool? isPlus;
  final VoidCallback onMembership;
  final VoidCallback onNotifications;
  final VoidCallback onPrivacy;
  final VoidCallback onAccount;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final bool plus = isPlus ?? false;
    final String membershipHelp = switch (isPlus) {
      true => l.profile_membershipPlus,
      false => l.profile_membershipFree,
      null => l.profile_membershipUnknown,
    };
    return Column(
      children: <Widget>[
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _SettingTile(
                  icon: Icons.workspace_premium_outlined,
                  tone: plus
                      ? AppColors.warningSurfaceStrong
                      : AppColors.tabBackground,
                  ink: plus ? AppColors.warningText : AppColors.textBody,
                  title: l.profile_membership,
                  help: membershipHelp,
                  onTap: onMembership,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SettingTile(
                  icon: Icons.notifications_none_rounded,
                  title: l.profile_notifications,
                  help: l.profile_notificationsHelp,
                  onTap: onNotifications,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: _SettingTile(
                  icon: Icons.shield_outlined,
                  title: l.profile_privacy,
                  help: l.profile_privacyHelp,
                  onTap: onPrivacy,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SettingTile(
                  icon: Icons.key_outlined,
                  title: l.profile_account,
                  help: l.profile_accountHelp,
                  onTap: onAccount,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.title,
    required this.help,
    required this.onTap,
    this.tone = AppColors.tabBackground,
    this.ink = AppColors.textBody,
  });

  final IconData icon;
  final Color tone;
  final Color ink;
  final String title;
  final String help;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 84),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _IconTile(icon: icon, tone: tone, ink: ink),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 19 / 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  help,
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
        ),
      ),
    );
  }
}

/// Kırmızı "Çıkış yap" satırı.
class ProfileLogoutRow extends StatelessWidget {
  const ProfileLogoutRow({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return _CardShell(
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
            child: Row(
              children: <Widget>[
                const _IconTile(
                  icon: Icons.logout_rounded,
                  tone: AppColors.errorSurfaceStrong,
                  ink: AppColors.error,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l.profile_logout,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 20 / 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
