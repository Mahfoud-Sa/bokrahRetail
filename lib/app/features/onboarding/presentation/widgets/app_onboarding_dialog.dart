import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Opens the [AppOnboardingDialog] respecting the ambient [Directionality].
Future<void> showAppOnboardingDialog(BuildContext context) {
  final direction = Directionality.of(context);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Directionality(
      textDirection: direction,
      child: const AppOnboardingDialog(),
    ),
  );
}

/// Interactive multi-step Quick Start / App Onboarding dialog showcasing the
/// core Bokrah Retail workflows.
class AppOnboardingDialog extends StatefulWidget {
  const AppOnboardingDialog({super.key});

  @override
  State<AppOnboardingDialog> createState() => _AppOnboardingDialogState();
}

class _AppOnboardingDialogState extends State<AppOnboardingDialog> {
  int _currentStep = 0;

  List<_OnboardingStepData> _buildSteps(AppLocalizations l10n) {
    return [
      _OnboardingStepData(
        icon: Icons.storefront_outlined,
        title: l10n.appOnboardingStep1Title,
        description: l10n.appOnboardingStep1Desc,
        bullets: [
          l10n.appOnboardingStep1Bullet1,
          l10n.appOnboardingStep1Bullet2,
          l10n.appOnboardingStep1Bullet3,
        ],
      ),
      _OnboardingStepData(
        icon: Icons.inventory_2_outlined,
        title: l10n.appOnboardingStep2Title,
        description: l10n.appOnboardingStep2Desc,
        bullets: [
          l10n.appOnboardingStep2Bullet1,
          l10n.appOnboardingStep2Bullet2,
          l10n.appOnboardingStep2Bullet3,
        ],
      ),
      _OnboardingStepData(
        icon: Icons.point_of_sale_outlined,
        title: l10n.appOnboardingStep3Title,
        description: l10n.appOnboardingStep3Desc,
        bullets: [
          l10n.appOnboardingStep3Bullet1,
          l10n.appOnboardingStep3Bullet2,
          l10n.appOnboardingStep3Bullet3,
        ],
      ),
      _OnboardingStepData(
        icon: Icons.design_services_outlined,
        title: l10n.appOnboardingStep4Title,
        description: l10n.appOnboardingStep4Desc,
        bullets: [
          l10n.appOnboardingStep4Bullet1,
          l10n.appOnboardingStep4Bullet2,
          l10n.appOnboardingStep4Bullet3,
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final steps = _buildSteps(l10n);
    final step = steps[_currentStep];
    final isFirst = _currentStep == 0;
    final isLast = _currentStep == steps.length - 1;

    return Dialog(
      key: const ValueKey('app_onboarding_dialog'),
      backgroundColor: tokens['surface']!,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                BkSpace.lg,
                BkSpace.md,
                BkSpace.sm,
                BkSpace.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                    child: Icon(
                      Icons.rocket_launch_outlined,
                      size: BkIconSize.medium,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: BkSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.appOnboardingTitle,
                          style: TextStyle(
                            fontSize: BkFontSize.body,
                            fontWeight: FontWeight.w700,
                            color: tokens['text']!,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.appOnboardingSubtitle,
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            color: tokens['muted']!,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('app_onboarding_close_button'),
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: BkIconSize.medium,
                      color: tokens['muted']!,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: tokens['border']!),

            // Step content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(BkSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Step counter + progress indicator
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${l10n.appOnboardingStep} ${_currentStep + 1} ${l10n.appOnboardingOf} ${steps.length}',
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.primary,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < steps.length; i++) ...[
                              if (i > 0) const SizedBox(width: 6),
                              InkWell(
                                key: ValueKey('app_onboarding_dot_$i'),
                                borderRadius: BorderRadius.circular(BkRadius.sm),
                                onTap: () => setState(() => _currentStep = i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: i == _currentStep ? 22 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: i == _currentStep
                                        ? colorScheme.primary
                                        : tokens['border']!,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: BkSpace.lg),

                    // Hero card for active step
                    Container(
                      padding: const EdgeInsets.all(BkSpace.lg),
                      decoration: BoxDecoration(
                        color: tokens['surfaceAlt']!,
                        borderRadius: BorderRadius.circular(BkRadius.md),
                        border: Border.all(
                          color: tokens['border']!,
                          width: BkBorderWidth.hairline,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(BkRadius.md),
                            ),
                            child: Icon(
                              step.icon,
                              size: 26,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: BkSpace.md),
                          Text(
                            step.title,
                            style: TextStyle(
                              fontSize: BkFontSize.body + 2,
                              fontWeight: FontWeight.w700,
                              color: tokens['text']!,
                            ),
                          ),
                          const SizedBox(height: BkSpace.xs),
                          Text(
                            step.description,
                            style: TextStyle(
                              fontSize: BkFontSize.small,
                              color: tokens['muted']!,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: BkSpace.md),
                          for (var i = 0; i < step.bullets.length; i++) ...[
                            if (i > 0) const SizedBox(height: BkSpace.sm),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 16,
                                    color: tokens['success'] ?? colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(width: BkSpace.sm),
                                Expanded(
                                  child: Text(
                                    step.bullets[i],
                                    style: TextStyle(
                                      fontSize: BkFontSize.small,
                                      color: tokens['text']!,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Divider(height: 1, color: tokens['border']!),

            // Footer navigation
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: BkSpace.lg,
                vertical: BkSpace.sm,
              ),
              child: Row(
                children: [
                  if (!isFirst)
                    OutlinedButton(
                      key: const ValueKey('app_onboarding_prev_button'),
                      onPressed: () => setState(() => _currentStep--),
                      child: Text(l10n.appOnboardingPrevious),
                    )
                  else
                    TextButton(
                      key: const ValueKey('app_onboarding_skip_button'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.close),
                    ),
                  const Spacer(),
                  if (isLast)
                    FilledButton.icon(
                      key: const ValueKey('app_onboarding_done_button'),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(l10n.appOnboardingGetStarted),
                    )
                  else
                    FilledButton(
                      key: const ValueKey('app_onboarding_next_button'),
                      onPressed: () => setState(() => _currentStep++),
                      child: Text(l10n.appOnboardingNext),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingStepData {
  final IconData icon;
  final String title;
  final String description;
  final List<String> bullets;

  const _OnboardingStepData({
    required this.icon,
    required this.title,
    required this.description,
    required this.bullets,
  });
}
