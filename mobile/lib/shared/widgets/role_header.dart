import 'dart:typed_data';

import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/role_header/header_profile_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Basliktaki ek eylem dugmesi (zilden once, en fazla 2 adet).
class RoleHeaderAction {
  const RoleHeaderAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
}

/// Saglayici yoksa `null` doner (cokmez); varsa degisimleri dinler.
T? _maybeWatch<T extends StateStreamableSource<Object?>>(BuildContext context) {
  try {
    return BlocProvider.of<T>(context, listen: true);
  } catch (_) {
    // ProviderNotFoundException: agacta bu cubit yok.
    return null;
  }
}

/// Hedef ekran zaten aciksa ayni sayfanin bir kopyasini daha itmez.
/// GoRouter disinda (or. testlerde) her zaman iter.
void _pushUnlessCurrent(BuildContext context, String location) {
  String? current;
  try {
    current = GoRouterState.of(context).uri.path;
  } catch (_) {
    // GoRouterState yok: konum bilinmiyor.
    current = null;
  }
  if (current == location) return;
  context.push(location);
}

/// Uc rolun (ogretmen/ogrenci/veli) tum ekranlarinin ustundeki lacivert panel (1D).
///
/// Avatar + ad + hap satiri + eylem dugmeleri + bildirim zili. Geri dugmesi
/// yoktur: geri donus sistem geri tusu/hareketiyle yapilir. Sagliyicilar
/// (AuthCubit, HeaderProfileCubit, NotificationsCubit) yoksa yedege duser.
class RoleHeader extends StatelessWidget {
  const RoleHeader({super.key, this.actions = const [], this.semanticTitle});

  /// Zilden once gosterilecek eylemler (veli Mesajlar dahil toplam en fazla 2).
  final List<RoleHeaderAction> actions;

  /// Ekran okuyucuya `header` olarak verilen sayfa adi (gorunur metin degildir).
  final String? semanticTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = _maybeWatch<AuthCubit>(context)?.state;
    final profile =
        _maybeWatch<HeaderProfileCubit>(context)?.state ??
        const HeaderProfileState();
    final unread =
        (_maybeWatch<NotificationsCubit>(context)?.state.unreadCount) ?? 0;

    final authRole = headerRoleOf(auth?.session?.roles ?? const <String>[]);
    final role = authRole != HeaderRole.other ? authRole : profile.role;
    final dataFresh = profile.role == role;
    final name = auth?.session?.fullName ?? '';

    final pills = <String>[];
    switch (role) {
      case HeaderRole.teacher:
        final subject = dataFresh ? profile.subject : null;
        if (subject != null && subject.isNotEmpty) pills.add(subject);
        pills.add(l10n.rolehdr_teacher);
      case HeaderRole.student:
        final grade = dataFresh ? profile.gradeLevel : null;
        if (grade != null && grade.isNotEmpty) {
          pills.add(
            RegExp(r'^\d+$').hasMatch(grade)
                ? l10n.rolehdr_grade(grade)
                : grade,
          );
        }
        pills.add(l10n.rolehdr_student);
      case HeaderRole.parent:
        pills.add(l10n.rolehdr_parent);
        final count = dataFresh ? profile.childCount : null;
        if (count != null) pills.add(l10n.rolehdr_children(count));
      case HeaderRole.other:
        break;
    }

    final buttons = <RoleHeaderAction>[
      if (role == HeaderRole.parent)
        RoleHeaderAction(
          icon: Icons.chat_bubble_outline_rounded,
          tooltip: l10n.rolehdr_messages,
          onPressed: () => _pushUnlessCurrent(context, '/messages'),
        ),
      ...actions,
    ].take(2).toList();

    final gap = role == HeaderRole.parent ? 10.0 : 14.0;
    final topInset = MediaQuery.paddingOf(context).top;

    Widget header = DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, topInset + 18, 16, 22),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              _Avatar(
                role: role,
                photo: dataFresh ? profile.photoBytes : null,
                tooltip: l10n.rolehdr_profile,
              ),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (pills.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          for (final pill in pills) _Pill(label: pill),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              for (final action in buttons) ...<Widget>[
                const SizedBox(width: 8),
                _HeaderButton(
                  icon: action.icon,
                  tooltip: action.tooltip,
                  onPressed: action.onPressed,
                ),
              ],
              const SizedBox(width: 8),
              _HeaderButton(
                icon: Icons.notifications_none_rounded,
                tooltip: l10n.rolehdr_notifications,
                badge: unread,
                onPressed: () => _pushUnlessCurrent(context, '/notifications'),
              ),
            ],
          ),
        ),
      ),
    );

    if (semanticTitle != null) {
      header = Semantics(
        container: true,
        header: true,
        label: semanticTitle,
        child: header,
      );
    }
    return header;
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.role,
    required this.photo,
    required this.tooltip,
  });

  final HeaderRole role;
  final Uint8List? photo;
  final String tooltip;

  String? get _route => switch (role) {
    HeaderRole.teacher => '/teacher-profile',
    HeaderRole.student => '/student/profile',
    HeaderRole.parent => '/parent/profile',
    HeaderRole.other => null,
  };

  @override
  Widget build(BuildContext context) {
    const silhouette = ColoredBox(
      color: AppColors.headerPillText,
      child: Icon(
        Icons.person_rounded,
        size: 38,
        color: AppColors.avatarSilhouette,
      ),
    );
    final image = photo == null || photo!.isEmpty
        ? silhouette
        : Image.memory(
            photo!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => silhouette,
          );
    final circle = Container(
      width: 60,
      height: 60,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
      ),
      padding: const EdgeInsets.all(3),
      child: ClipOval(child: image),
    );
    final route = _route;
    if (route == null) return circle;
    return Semantics(
      button: true,
      label: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          // Ogrenci/veli profili sekme kokudur (go); ogretmen profili itilir.
          if (role == HeaderRole.teacher) {
            _pushUnlessCurrent(context, route);
          } else {
            context.go(route);
          }
        },
        child: ExcludeSemantics(child: circle),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.headerPill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.headerPillText,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badge = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badge;

  @override
  Widget build(BuildContext context) {
    // Ipucu yalniz gorsel: etiket zaten Semantics'te, iki kez okunmasin.
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: AppColors.headerPill,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onPressed,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: <Widget>[
                  ExcludeSemantics(
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  if (badge > 0)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 18),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.amber,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.primary,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          badge > 99 ? '99+' : '$badge',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.amberInk,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                          ),
                        ),
                      ),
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
