import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Opens the notifications panel without covering the entire workspace.
///
/// - Desktop (`>= 800px`): Compact floating popover anchored below the TopBar
///   at the directional end (top-right in LTR, top-left in RTL).
/// - Mobile (`< 800px`): Modal bottom sheet capped at 65% of viewport height.
Future<void> showNotificationsPanel(BuildContext context) {
  final size = MediaQuery.of(context).size;
  final isMobile = size.width < 800;
  final isArabic =
      context.read<SettingsCubit>().state.locale.languageCode == 'ar';
  final textDirection = isArabic ? TextDirection.rtl : TextDirection.ltr;

  if (isMobile) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: BoxConstraints(maxHeight: size.height * 0.65),
      builder: (sheetContext) {
        return Directionality(
          textDirection: textDirection,
          child: NotificationsPanel(
            isBottomSheet: true,
            onClose: () => Navigator.of(sheetContext).pop(),
          ),
        );
      },
    );
  }

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.14),
    transitionDuration: BkTransition.color.duration,
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return Directionality(
        textDirection: textDirection,
        child: SafeArea(
          child: Align(
            alignment: AlignmentDirectional.topEnd,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                top: 64,
                end: BkSpace.lg,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 380,
                  maxHeight: 480,
                ),
                child: NotificationsPanel(
                  isBottomSheet: false,
                  onClose: () => Navigator.of(dialogContext).pop(),
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: BkEasing.enter,
        reverseCurve: BkEasing.exit,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Compact notifications panel used in desktop popovers and mobile bottom sheets.
class NotificationsPanel extends StatelessWidget {
  final bool isBottomSheet;
  final VoidCallback? onClose;

  const NotificationsPanel({
    super.key,
    this.isBottomSheet = false,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final isArabic =
        context.watch<SettingsCubit>().state.locale.languageCode == 'ar';

    final title =
        l10n?.notifications ?? (isArabic ? 'الإشعارات' : 'Notifications');
    final emptyTitle =
        l10n?.noNewNotifications ??
        (isArabic ? 'لا توجد إشعارات جديدة' : 'No new notifications');
    final emptySubtitle =
        l10n?.noNewNotificationsSubtitle ??
        (isArabic
            ? 'أنت على اطلاع بكل جديد. ستظهر هنا تنبيهات المتجر والتحديثات المهمة.'
            : "You're all caught up. Important store alerts and updates will appear here.");

    final borderRadius = isBottomSheet
        ? const BorderRadius.vertical(top: Radius.circular(BkRadius.xl))
        : BorderRadius.circular(BkRadius.lg);

    return Material(
      key: const ValueKey('notifications_panel'),
      color: tokens['surface']!,
      borderRadius: borderRadius,
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: isBottomSheet
              ? null
              : Border.all(
                  color: tokens['border']!,
                  width: BkBorderWidth.hairline,
                ),
          boxShadow: isBottomSheet ? null : const [BkShadow.floating],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isBottomSheet)
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: BkSpace.sm),
                  decoration: BoxDecoration(
                    color: tokens['border']!,
                    borderRadius: BorderRadius.circular(BkRadius.pill),
                  ),
                ),
              ),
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
                  Icon(
                    Icons.notifications_outlined,
                    size: BkIconSize.medium,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: BkSpace.sm),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: BkFontSize.body,
                        fontWeight: FontWeight.w700,
                        color: tokens['text']!,
                      ),
                    ),
                  ),
                  if (onClose != null)
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(BkRadius.md),
                        child: InkWell(
                          key: const ValueKey('notifications_close_button'),
                          splashFactory: InkRipple.splashFactory,
                          borderRadius: BorderRadius.circular(BkRadius.md),
                          hoverColor: tokens['surfaceAlt']!,
                          onTap: onClose,
                          child: Icon(
                            Icons.close_rounded,
                            size: BkIconSize.medium,
                            color: tokens['muted']!,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Divider(
              height: BkBorderWidth.hairline,
              thickness: BkBorderWidth.hairline,
              color: tokens['border']!,
            ),

            // Body (empty state)
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: BkSpace.xl,
                  vertical: BkSpace.xxl,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: tokens['surfaceAlt']!,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.notifications_none_outlined,
                        size: BkIconSize.standard,
                        color: tokens['muted']!,
                      ),
                    ),
                    const SizedBox(height: BkSpace.md),
                    Text(
                      emptyTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: BkFontSize.small,
                        fontWeight: FontWeight.w600,
                        color: tokens['text']!,
                      ),
                    ),
                    const SizedBox(height: BkSpace.xs),
                    Text(
                      emptySubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: BkFontSize.caption,
                        color: tokens['muted']!,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Standalone fallback wrapper kept for route compatibility.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic =
        context.watch<SettingsCubit>().state.locale.languageCode == 'ar';
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: NotificationsPanel(
                onClose: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
