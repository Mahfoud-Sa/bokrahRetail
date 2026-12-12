import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/onboarding/presentation/widgets/app_onboarding_dialog.dart';
import 'package:flutter/material.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

/// Holds the [GlobalKey] targets highlighted during the interactive
/// [TutorialCoachMark] onboarding tour on `HomePage`.
class HomeOnboardingTargets {
  final GlobalKey posKey;
  final GlobalKey purchasesKey;
  final GlobalKey itemsKey;
  final GlobalKey accountMenuKey;

  const HomeOnboardingTargets({
    required this.posKey,
    required this.purchasesKey,
    required this.itemsKey,
    required this.accountMenuKey,
  });
}

class _TourStepSpec {
  final String id;
  final GlobalKey key;
  final IconData icon;
  final String title;
  final String description;
  final List<String> bullets;
  final ContentAlign align;

  const _TourStepSpec({
    required this.id,
    required this.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.bullets,
    required this.align,
  });
}

bool _isTargetMountedAndVisible(GlobalKey key) {
  final ctx = key.currentContext;
  if (ctx == null) return false;
  final renderObject = ctx.findRenderObject();
  if (renderObject is! RenderBox || !renderObject.hasSize) return false;
  return renderObject.size.width > 0 && renderObject.size.height > 0;
}

/// Launches an interactive spotlight tour using [TutorialCoachMark] for the
/// mounted [targets].
///
/// Falls back to [showAppOnboardingDialog] if no targets are currently mounted
/// (for example on compact mobile layouts while the navigation drawer is closed).
TutorialCoachMark? showAppOnboardingTour({
  required BuildContext context,
  required HomeOnboardingTargets targets,
  VoidCallback? onFinish,
}) {
  final l10n = AppLocalizations.of(context)!;
  final direction = Directionality.of(context);
  final isRtl = direction == TextDirection.rtl;
  final sidebarAlign = isRtl ? ContentAlign.left : ContentAlign.right;

  final candidateSteps = <_TourStepSpec>[
    _TourStepSpec(
      id: 'tour_account_store',
      key: targets.accountMenuKey,
      icon: Icons.storefront_outlined,
      title: l10n.appOnboardingStep1Title,
      description: l10n.appOnboardingStep1Desc,
      bullets: [
        l10n.appOnboardingStep1Bullet1,
        l10n.appOnboardingStep1Bullet2,
        l10n.appOnboardingStep1Bullet3,
      ],
      align: ContentAlign.bottom,
    ),
    _TourStepSpec(
      id: 'tour_items_inventory',
      key: targets.itemsKey,
      icon: Icons.inventory_2_outlined,
      title: l10n.appOnboardingStep2Title,
      description: l10n.appOnboardingStep2Desc,
      bullets: [
        l10n.appOnboardingStep2Bullet1,
        l10n.appOnboardingStep2Bullet2,
        l10n.appOnboardingStep2Bullet3,
      ],
      align: sidebarAlign,
    ),
    _TourStepSpec(
      id: 'tour_pos',
      key: targets.posKey,
      icon: Icons.point_of_sale_outlined,
      title: l10n.appOnboardingStep3Title,
      description: l10n.appOnboardingStep3Desc,
      bullets: [
        l10n.appOnboardingStep3Bullet1,
        l10n.appOnboardingStep3Bullet2,
        l10n.appOnboardingStep3Bullet3,
      ],
      align: sidebarAlign,
    ),
    _TourStepSpec(
      id: 'tour_purchases_documents',
      key: targets.purchasesKey,
      icon: Icons.design_services_outlined,
      title: l10n.appOnboardingStep4Title,
      description: l10n.appOnboardingStep4Desc,
      bullets: [
        l10n.appOnboardingStep4Bullet1,
        l10n.appOnboardingStep4Bullet2,
        l10n.appOnboardingStep4Bullet3,
      ],
      align: sidebarAlign,
    ),
  ];

  final activeSteps = candidateSteps
      .where((step) => _isTargetMountedAndVisible(step.key))
      .toList(growable: false);

  if (activeSteps.isEmpty) {
    showAppOnboardingDialog(context).whenComplete(() => onFinish?.call());
    return null;
  }

  final focusTargets = <TargetFocus>[
    for (var i = 0; i < activeSteps.length; i++)
      TargetFocus(
        identify: activeSteps[i].id,
        keyTarget: activeSteps[i].key,
        shape: ShapeLightFocus.RRect,
        radius: BkRadius.md,
        enableOverlayTab: true,
        contents: [
          TargetContent(
            align: activeSteps[i].align,
            builder: (contentContext, controller) {
              return Directionality(
                textDirection: direction,
                child: _CoachMarkCard(
                  step: activeSteps[i],
                  stepIndex: i,
                  totalSteps: activeSteps.length,
                  onPrevious: i > 0 ? controller.previous : null,
                  onNext: i < activeSteps.length - 1 ? controller.next : null,
                  onFinish: controller.next,
                  onSkip: controller.skip,
                ),
              );
            },
          ),
        ],
      ),
  ];

  final coachMark = TutorialCoachMark(
    targets: focusTargets,
    colorShadow: Colors.black,
    opacityShadow: 0.78,
    paddingFocus: 6,
    hideSkip: true,
    focusAnimationDuration: const Duration(milliseconds: 300),
    unFocusAnimationDuration: const Duration(milliseconds: 200),
    onFinish: onFinish,
    onSkip: () {
      onFinish?.call();
      return true;
    },
  );

  coachMark.show(context: context);
  return coachMark;
}

class _CoachMarkCard extends StatelessWidget {
  final _TourStepSpec step;
  final int stepIndex;
  final int totalSteps;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onFinish;
  final VoidCallback onSkip;

  const _CoachMarkCard({
    required this.step,
    required this.stepIndex,
    required this.totalSteps,
    required this.onPrevious,
    required this.onNext,
    required this.onFinish,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isLast = stepIndex == totalSteps - 1;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Material(
        key: const ValueKey('onboarding_coach_mark_card'),
        color: tokens['surface']!,
        elevation: BkElevation.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.lg),
          side: BorderSide(
            color: tokens['border']!,
            width: BkBorderWidth.hairline,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(BkSpace.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step counter & close button
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                    child: Icon(
                      step.icon,
                      size: BkIconSize.medium,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: BkSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${l10n.appOnboardingStep} ${stepIndex + 1} ${l10n.appOnboardingOf} $totalSteps',
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.primary,
                          ),
                        ),
                        Text(
                          step.title,
                          style: TextStyle(
                            fontSize: BkFontSize.body,
                            fontWeight: FontWeight.w700,
                            color: tokens['text']!,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('onboarding_coach_skip_button'),
                    tooltip: l10n.close,
                    visualDensity: VisualDensity.compact,
                    onPressed: onSkip,
                    icon: Icon(
                      Icons.close_rounded,
                      size: BkIconSize.small + 2,
                      color: tokens['muted']!,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BkSpace.sm),
              Text(
                step.description,
                style: TextStyle(
                  fontSize: BkFontSize.small,
                  color: tokens['muted']!,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: BkSpace.md),
              for (var i = 0; i < step.bullets.length; i++) ...[
                if (i > 0) const SizedBox(height: BkSpace.xs + 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        size: 15,
                        color: tokens['success'] ?? colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: BkSpace.xs + 2),
                    Expanded(
                      child: Text(
                        step.bullets[i],
                        style: TextStyle(
                          fontSize: BkFontSize.small,
                          color: tokens['text']!,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: BkSpace.md),
              Divider(height: 1, color: tokens['border']!),
              const SizedBox(height: BkSpace.sm),
              Row(
                children: [
                  if (onPrevious != null)
                    OutlinedButton(
                      key: const ValueKey('onboarding_coach_prev_button'),
                      onPressed: onPrevious,
                      child: Text(l10n.appOnboardingPrevious),
                    )
                  else
                    TextButton(
                      onPressed: onSkip,
                      child: Text(l10n.close),
                    ),
                  const Spacer(),
                  if (isLast)
                    FilledButton.icon(
                      key: const ValueKey('onboarding_coach_done_button'),
                      onPressed: onFinish,
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: Text(l10n.appOnboardingGetStarted),
                    )
                  else
                    FilledButton(
                      key: const ValueKey('onboarding_coach_next_button'),
                      onPressed: onNext,
                      child: Text(l10n.appOnboardingNext),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
