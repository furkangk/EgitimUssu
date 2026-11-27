import 'package:egitim_ussu_mobile/core/money/money.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/payments/presentation/widgets/declare_paid_sheet.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/s2_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Veli paneline özgü alt navigasyon. Öğretmen [AppBottomNav]'inden ayrıdır çünkü
/// veli sekmeleri farklıdır (Ana Sayfa · Çocuklar · Bildirimler · Profil).
enum ParentNavTab {
  home(Icons.home_rounded, '/parent'),
  children(Icons.family_restroom_rounded, '/parent/children'),
  notifications(Icons.notifications_rounded, '/parent/notifications'),
  profile(Icons.person_rounded, '/parent/profile'),
  none(Icons.circle, '');

  const ParentNavTab(this.icon, this.route);

  final IconData icon;
  final String route;
  String label(BuildContext context) => switch (this) {
    home => AppLocalizations.of(context).p21parent_navHome,
    children => AppLocalizations.of(context).p21parent_navChildren,
    notifications => AppLocalizations.of(context).p21parent_navNotifications,
    profile => AppLocalizations.of(context).p21parent_profile,
    none => '',
  };
}

class ParentBottomNav extends StatelessWidget {
  const ParentBottomNav({super.key, required this.current});

  final ParentNavTab current;

  static const List<ParentNavTab> _tabs = <ParentNavTab>[
    ParentNavTab.home,
    ParentNavTab.children,
    ParentNavTab.notifications,
    ParentNavTab.profile,
  ];

  static const Map<ParentNavTab, (IconData, IconData)> _icons =
      <ParentNavTab, (IconData, IconData)>{
        ParentNavTab.home: (Icons.home_outlined, Icons.home_rounded),
        ParentNavTab.children: (Icons.group_outlined, Icons.group),
        ParentNavTab.notifications: (
          Icons.notifications_none,
          Icons.notifications,
        ),
        ParentNavTab.profile: (Icons.person_outline, Icons.person),
      };

  @override
  Widget build(BuildContext context) {
    return S2NavBar(
      items: <S2NavItem>[
        for (final tab in _tabs)
          S2NavItem(
            icon: _icons[tab]!.$1,
            selectedIcon: _icons[tab]!.$2,
            label: tab.label(context),
            selected: tab == current,
            onTap: () => context.go(tab.route),
          ),
      ],
    );
  }
}

/// Kart kabuğu — başlık + isteğe bağlı ikon + içerik.
class ParentCard extends StatelessWidget {
  const ParentCard({
    super.key,
    required this.child,
    this.title,
    this.icon,
    this.iconColor,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final String? title;
  final IconData? icon;
  final Color? iconColor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (title != null) ...<Widget>[
              Row(
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 18, color: iconColor ?? AppColors.primary),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    title!,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Küçük KPI kutucuğu — ikon + değer + etiket.
class ParentStatTile extends StatelessWidget {
  const ParentStatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Durum rozeti (bağ durumu için renk kodlu).
class ParentStatusBadge extends StatelessWidget {
  const ParentStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    late final Color color;
    late final String label;
    switch (status) {
      case 'Approved':
        color = AppColors.accentGreen;
        label = AppLocalizations.of(context).p21_approved;
        break;
      case 'Pending':
        color = AppColors.accentOrange;
        label = AppLocalizations.of(context).p21_pending;
        break;
      case 'Rejected':
        color = AppColors.accentRed;
        label = AppLocalizations.of(context).p21_rejected;
        break;
      default:
        color = AppColors.textSecondary;
        label = AppLocalizations.of(context).p21_revoked;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Basit haftalık çubuk grafik (fl_chart bağımlılığı olmadan; sağlam & hafif).
class ParentWeeklyBars extends StatelessWidget {
  const ParentWeeklyBars({super.key, required this.minutesPerDay});

  final List<int> minutesPerDay;

  @override
  Widget build(BuildContext context) {
    final maxMinutes = minutesPerDay.isEmpty
        ? 1
        : minutesPerDay.reduce((a, b) => a > b ? a : b);
    final safeMax = maxMinutes == 0 ? 1 : maxMinutes;
    return SizedBox(
      height: 130,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List<Widget>.generate(7, (index) {
          final minutes = index < minutesPerDay.length
              ? minutesPerDay[index]
              : 0;
          final ratio = minutes / safeMax;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  Text(
                    '$minutes',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 9,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: (90 * ratio).clamp(4, 90).toDouble(),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: <Color>[AppColors.primary, AppColors.secondary],
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat.E(
                      Localizations.localeOf(context).toString(),
                    ).format(DateTime(2024, 1, 1 + index)),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

String formatMinutes(BuildContext context, int minutes) =>
    AppLocalizations.of(context).p20parent_minutes(minutes);

/// Live totals include all records; the lines are the server's newest twenty.
class ParentPaymentSection extends StatelessWidget {
  const ParentPaymentSection({super.key, required this.dashboard});
  final ChildDashboard dashboard;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ParentCard(
      title: l.p20parent_payments,
      icon: Icons.account_balance_wallet_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (dashboard.paymentSummaries.isEmpty) Text(l.p21pay_noRecords),
          for (final summary in dashboard.paymentSummaries) ...[
            Text(
              summary.currency,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final row in [
              (l.p20parent_expected, summary.expectedTotal),
              (l.p20parent_collected, summary.collectedTotal),
              (l.p20parent_outstanding, summary.outstandingTotal),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  children: [
                    Text(row.$1),
                    Text(Money(row.$2, summary.currency).formatTr()),
                  ],
                ),
              ),
          ],
          if (dashboard.paymentLines.isNotEmpty) Text(l.p21pay_latestTwenty),
          for (final line in dashboard.paymentLines)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(line.description),
                    Text(
                      Money(line.outstandingAmount, line.currency).formatTr(),
                    ),
                    if (line.status != 'Cancelled')
                      OutlinedButton(
                        onPressed: () async {
                          final cubit = context.read<ParentCubit>();
                          final session = context
                              .read<AuthCubit>()
                              .state
                              .session;
                          final changed = await showModalBottomSheet<bool>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => DeclarePaidSheet(line: line),
                          );
                          if (changed == true &&
                              !cubit.isClosed &&
                              session != null) {
                            await cubit.refresh(
                              session.userId,
                              fullName: session.fullName,
                            );
                          }
                        },
                        child: Text(
                          line.canDeclare ? l.p21pay_declare : l.p21pay_status,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
