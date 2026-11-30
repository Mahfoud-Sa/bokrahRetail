import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_state.dart';

/// Displays the active workstation-local Custom App Icon when configured,
/// falling back to the default Bokrah brand icon otherwise.
class AppBrandIcon extends StatelessWidget {
  final double size;
  final double borderRadius;
  final IconData fallbackIcon;
  final double? fallbackIconSize;
  final Color? fallbackBackgroundColor;
  final Color? fallbackIconColor;
  final bool showBoxShadow;
  final bool showFallbackContainer;

  const AppBrandIcon({
    super.key,
    this.size = 42,
    this.borderRadius = 10,
    this.fallbackIcon = Icons.storefront_rounded,
    this.fallbackIconSize,
    this.fallbackBackgroundColor,
    this.fallbackIconColor,
    this.showBoxShadow = false,
    this.showFallbackContainer = true,
  });

  @override
  Widget build(BuildContext context) {
    AppIconCubit? cubit;
    try {
      cubit = context.read<AppIconCubit>();
    } catch (_) {
      cubit = null;
    }

    if (cubit == null) {
      return _buildFallback(context);
    }

    return BlocBuilder<AppIconCubit, AppIconState>(
      bloc: cubit,
      buildWhen: (prev, curr) =>
          prev.hasCustomIcon != curr.hasCustomIcon ||
          prev.activeCustomPreviewBytes != curr.activeCustomPreviewBytes,
      builder: (context, state) {
        final bytes = state.activeCustomPreviewBytes;
        if (state.hasCustomIcon && bytes != null) {
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: showBoxShadow
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: Image.memory(
                bytes,
                key: const ValueKey('custom_app_brand_icon_image'),
                width: size,
                height: size,
                fit: BoxFit.contain,
              ),
            ),
          );
        }

        return _buildFallback(context);
      },
    );
  }

  Widget _buildFallback(BuildContext context) {
    final iconSize = fallbackIconSize ?? (size * 0.52);
    final iconColor =
        fallbackIconColor ??
        (showFallbackContainer
            ? Colors.white
            : Theme.of(context).colorScheme.primary);

    if (!showFallbackContainer) {
      return Icon(fallbackIcon, size: iconSize, color: iconColor);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: fallbackBackgroundColor ?? AppTheme.actionBlue,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: showBoxShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Icon(fallbackIcon, color: iconColor, size: iconSize),
    );
  }
}
