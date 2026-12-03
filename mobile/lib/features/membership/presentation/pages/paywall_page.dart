import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/premium_features.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/widgets/membership_widgets.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// "Plus'a geç" vitrini (PL1, 2026-12-02): rolün kapılı hakları, tek eylem (ücretsiz
/// deneme), yan yana fiyatlar ve "Arkadaşını getir".
///
/// Plan kataloğu ucu **anonim**dir. Satın alma P28'e kadar yoktur; çalışan iki yol
/// ücretsiz deneme ve referans ödülüdür. Yıllık kazanç sabit yazılmaz, katalogdan hesaplanır.
class PaywallPage extends StatelessWidget {
  const PaywallPage({super.key, this.fromMembership = false, this.clock});

  /// Vitrin Üyelik ekranından açıldıysa "Üyeliğini yönet" / "Arkadaşını getir" geri
  /// döner; aksi hâlde Üyelik ekranını iter (yığında ikinci Üyelik kopyası oluşmaz).
  final bool fromMembership;

  /// Kalan gün hesabı için saat (testte sabitlenir).
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    final roles = context.select(
      (AuthCubit cubit) => cubit.state.session?.roles ?? const <String>[],
    );
    final role = membershipRoleFor(roles);
    final l10n = AppLocalizations.of(context);

    return MembershipScaffold(
      title: l10n.membership_premium,
      child: BlocConsumer<MembershipCubit, MembershipState>(
        listenWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage ||
            previous.successMessage != current.successMessage,
        listener: (context, state) {
          final message = state.successMessage ?? state.errorMessage;
          if (message == null) {
            return;
          }
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
          context.read<MembershipCubit>().clearMessages();
        },
        builder: (context, state) {
          if (state.isLoading) {
            return LoadingStateView(message: l10n.membership_loadingPlans);
          }

          final plans = state.sellablePlans
              .where((plan) => plan.role == role)
              .toList();
          final monthly = _firstWhereOrNull(plans, (p) => !p.isYearly);
          final yearly = _firstWhereOrNull(plans, (p) => p.isYearly);
          // Deneme kullanıcı başına bir kezdir; Plus olana ve denemeyi
          // kullanmış olana gösterilmez.
          final trialPlan = state.isPremium || state.membership.hasUsedTrial
              ? null
              : _firstWhereOrNull(plans, (p) => p.hasTrial);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: <Widget>[
              _Showcase(
                role: role,
                membership: state.membership,
                trialPlan: trialPlan,
                isBusy: state.isBusy,
                now: (clock ?? DateTime.now)(),
                onStartTrial: trialPlan == null
                    ? null
                    : () => context.read<MembershipCubit>().startTrial(
                        trialPlan.code,
                      ),
                onManage: () => _openMembership(context),
              ),
              const SizedBox(height: 12),
              if (plans.isEmpty)
                EmptyStateView(
                  title: l10n.membership_noPlansAvailable,
                  subtitle:
                      l10n.membership_thereAreNoMembershipPlansForThisRoleYet,
                )
              else
                _PricesCard(
                  monthly: monthly,
                  yearly: yearly,
                  showTrial: !state.membership.hasUsedTrial,
                ),
              const SizedBox(height: 12),
              _ReferralRow(
                rewardMonths: state.referral?.rewardMonths ?? 1,
                onTap: () => _openMembership(context),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openMembership(BuildContext context) {
    if (fromMembership && context.canPop()) {
      context.pop();
      return;
    }
    context.push('/membership');
  }
}

/// Lacivert vitrin kartı: rol hapı, başlık, haklar ve tek eylem.
class _Showcase extends StatelessWidget {
  const _Showcase({
    required this.role,
    required this.membership,
    required this.trialPlan,
    required this.isBusy,
    required this.now,
    required this.onStartTrial,
    required this.onManage,
  });

  final String role;
  final MembershipSnapshot membership;
  final MembershipPlan? trialPlan;
  final bool isBusy;
  final DateTime now;
  final VoidCallback? onStartTrial;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isPlus = membership.isPremium;
    final isTrial = isPlus && membership.isTrialing;

    final pill = !isPlus
        ? switch (role) {
            'Student' => l10n.membership_pillStudent,
            'Parent' => l10n.membership_pillParent,
            _ => l10n.membership_pillTeacher,
          }
        : (isTrial ? l10n.membership_pillTrial : l10n.membership_pillPlus);
    final headline = !isPlus
        ? switch (role) {
            'Student' => l10n.membership_headlineStudent,
            'Parent' => l10n.membership_headlineParent,
            _ => l10n.membership_headlineTeacher,
          }
        : (isTrial
              ? l10n.membership_headlineTrial
              : l10n.membership_headlinePlus);
    final until = isPlus ? _untilText(context) : null;
    final note = !isPlus
        ? (trialPlan != null
              ? l10n.membership_trialNote(trialPlan!.trialDays.toString())
              : (membership.hasUsedTrial
                    ? l10n.membership_trialUsedNote
                    : null))
        : (isTrial
              ? l10n.membership_trialRunningNote
              : l10n.membership_plusNote);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(10, 5, 12, 5),
            decoration: BoxDecoration(
              color: AppColors.headerPill,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 14,
                  color: AppColors.accentGreen,
                ),
                const SizedBox(width: 6),
                Text(
                  pill,
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.headerPillText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              headline,
              style: textTheme.headlineSmall?.copyWith(
                color: AppColors.surface,
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
            ),
          ),
          if (until != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              until,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.headerPillText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          for (final benefit in premiumBenefitsFor(role)) ...<Widget>[
            _BenefitRow(
              title: _benefitTitle(l10n, benefit),
              note: isPlus
                  ? l10n.membership_included
                  : _benefitFreeNote(
                      l10n,
                      benefit,
                      membership.entitlement.maxStudents,
                    ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
          if (!isPlus && onStartTrial != null)
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: isBusy ? null : onStartTrial,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accentGreen,
                  foregroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                child: Text(
                  l10n.membership_tryFreeForDays(
                    trialPlan!.trialDays.toString(),
                  ),
                ),
              ),
            ),
          if (isPlus)
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed: onManage,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.surface, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(l10n.membership_manage),
              ),
            ),
          if (note != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              note,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.headerPillText,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String? _untilText(BuildContext context) {
    final until = membership.effectiveUntilUtc;
    if (until == null) {
      return null;
    }
    final l10n = AppLocalizations.of(context);
    final date = DateFormat.yMMMMd(
      Localizations.localeOf(context).toString(),
    ).format(until.toLocal());
    if (!membership.isTrialing) {
      return l10n.membership_untilDate(date);
    }
    final minutes = until.difference(now).inMinutes;
    final days = minutes <= 0 ? 0 : (minutes / Duration.minutesPerDay).ceil();
    return l10n.membership_untilDateDaysLeft(date, days);
  }
}

String _benefitTitle(
  AppLocalizations l10n,
  PremiumBenefit benefit,
) => switch (benefit) {
  PremiumBenefit.unlimitedStudents => l10n.membership_benefitUnlimitedStudents,
  PremiumBenefit.pdfStudentReport => l10n.membership_benefitPdfStudentReport,
  PremiumBenefit.fullHistory => l10n.membership_benefitFullHistory,
  PremiumBenefit.targetTracking => l10n.membership_benefitTargetTracking,
  PremiumBenefit.pdfProgressReport => l10n.membership_benefitPdfProgressReport,
  PremiumBenefit.weeklySummary => l10n.membership_benefitWeeklySummary,
  PremiumBenefit.assignmentAlerts => l10n.membership_benefitAssignmentAlerts,
  PremiumBenefit.lessonPaymentAlerts =>
    l10n.membership_benefitLessonPaymentAlerts,
};

String _benefitFreeNote(
  AppLocalizations l10n,
  PremiumBenefit benefit,
  int freeMaxStudents,
) => switch (benefit) {
  PremiumBenefit.unlimitedStudents => l10n.membership_freeUpToStudents(
    freeMaxStudents,
  ),
  PremiumBenefit.fullHistory => l10n.membership_freeLast30Days,
  PremiumBenefit.weeklySummary => l10n.membership_freeNotSent,
  PremiumBenefit.assignmentAlerts => l10n.membership_assignmentAlertsNote,
  PremiumBenefit.lessonPaymentAlerts => l10n.membership_lessonPaymentAlertsNote,
  PremiumBenefit.pdfStudentReport ||
  PremiumBenefit.targetTracking ||
  PremiumBenefit.pdfProgressReport => l10n.membership_freeNone,
};

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.title, required this.note});

  final String title;
  final String note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
            color: AppColors.accentGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 16,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: textTheme.titleSmall?.copyWith(
                  color: AppColors.surface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                note,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.headerPillText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Aylık ve yıllık fiyat yan yana; yıllık kazanç yalnız iki plan birlikteyken hesaplanır.
class _PricesCard extends StatelessWidget {
  const _PricesCard({
    required this.monthly,
    required this.yearly,
    required this.showTrial,
  });

  final MembershipPlan? monthly;
  final MembershipPlan? yearly;

  /// Denemeyi kullanmış kullanıcıya "İlk ay ücretsiz" yazılmaz.
  final bool showTrial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final m = monthly;
    final y = yearly;

    String? savings;
    String? perMonth;
    if (m != null && y != null && m.price > 0) {
      final saved = m.price * 12 - y.price;
      if (saved > 0) {
        final months = (saved / m.price).round();
        savings = months >= 1
            ? l10n.membership_monthsFree(months)
            : l10n.membership_percentOff(
                (saved / (m.price * 12) * 100).round(),
              );
      }
      perMonth = l10n.membership_perMonthPrice(
        _price(l10n, locale, y.price / 12, y.currency),
      );
    }

    return MembershipPanel(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              l10n.membership_pricesTitle,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (m != null)
                  Expanded(
                    child: _PriceTile(
                      label: l10n.membership_monthly,
                      price: _price(l10n, locale, m.price, m.currency),
                      period: l10n.membership_everyMonth,
                      note: showTrial && m.hasTrial
                          ? (m.trialDays >= 30
                                ? l10n.membership_firstMonthFree
                                : l10n.membership_daysFree(
                                    m.trialDays.toString(),
                                  ))
                          : null,
                    ),
                  ),
                if (m != null && y != null) const SizedBox(width: 10),
                if (y != null)
                  Expanded(
                    child: _PriceTile(
                      label: l10n.membership_yearly,
                      price: _price(l10n, locale, y.price, y.currency),
                      period: l10n.membership_oncePerYear,
                      note: perMonth,
                      badge: savings,
                      highlighted: savings != null,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceTile extends StatelessWidget {
  const _PriceTile({
    required this.label,
    required this.price,
    required this.period,
    this.note,
    this.badge,
    this.highlighted = false,
  });

  final String label;
  final String price;
  final String period;
  final String? note;
  final String? badge;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: highlighted ? AppColors.successSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: highlighted ? AppColors.accentGreen : AppColors.border,
              width: highlighted ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: textTheme.labelLarge?.copyWith(
                  color: AppColors.textBody,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                price,
                style: textTheme.headlineSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                period,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (note != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  note!,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.successText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (badge != null)
          Positioned(
            top: -11,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.accentGreen,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badge!,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// "Arkadaşını getir": kod ve kod kullanma Üyelik ekranındadır.
class _ReferralRow extends StatelessWidget {
  const _ReferralRow({required this.rewardMonths, required this.onTap});

  final int rewardMonths;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.successSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.card_giftcard_rounded,
                    size: 22,
                    color: AppColors.successText,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.membership_inviteAFriend,
                        style: textTheme.titleSmall?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.membership_referralSubtitle(rewardMonths),
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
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
    );
  }
}

/// `TRY` kullanıcıya "TL" diye yazılır; tam sayı fiyat kuruşsuz, kesirli fiyat iki haneli.
String _price(
  AppLocalizations l10n,
  String locale,
  double amount,
  String currency,
) {
  final whole = amount == amount.roundToDouble();
  final format = NumberFormat.decimalPatternDigits(
    locale: locale,
    decimalDigits: whole ? 0 : 2,
  );
  final unit = currency == 'TRY' ? l10n.membership_currencyTry : currency;
  return '${format.format(amount)} $unit';
}

T? _firstWhereOrNull<T>(List<T> items, bool Function(T) test) {
  for (final item in items) {
    if (test(item)) {
      return item;
    }
  }
  return null;
}
