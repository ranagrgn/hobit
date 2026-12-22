import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/screen_fit.dart';

/// "‹ Back" link used at the top of secondary screens.
class BackLink extends StatelessWidget {
  const BackLink({super.key, required this.onTap, this.label = 'Back'});

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.chevron_left, size: 20, color: AppColors.primary),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Large screen title + supporting line, as in the mockups.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.subtitle, this.onBack, this.trailing});

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onBack != null && !context.isCompact) ...[
          BackLink(onTap: onBack!),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            // On its side the phone has no height for a separate back link.
            if (onBack != null && context.isCompact)
              IconButton(
                tooltip: 'Back',
                onPressed: onBack,
                style: IconButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(40, 40),
                  alignment: Alignment.centerLeft,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.chevron_left, size: 26, color: AppColors.primary),
              ),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: context.fit(30, 22),
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.4,
                  color: AppColors.primary,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        if (subtitle != null) ...[
          SizedBox(height: context.fit(4, 2)),
          Text(
            subtitle!,
            style: TextStyle(fontSize: context.fit(13, 12), color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.color = AppColors.card,
    this.borderColor,
  });

  final Widget child;

  /// Defaults to 16, or 12 on a compact screen.
  final EdgeInsetsGeometry? padding;
  final Color color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(context.fit(16, 12)),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: child,
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: context.fit(const EdgeInsets.only(bottom: 8), const EdgeInsets.only(bottom: 5)),
      child: Text(
        text,
        style: TextStyle(
          fontSize: context.fit(13, 12),
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: context.fit(
        const EdgeInsets.only(bottom: 10, top: 4),
        const EdgeInsets.only(bottom: 6),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: context.fit(12, 11),
          fontWeight: FontWeight.w500,
          letterSpacing: 0.6,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Primary filled button with optional loading state.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.leading,
    this.trailing,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? leading;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[Icon(leading, size: 18), const SizedBox(width: 8)],
                Text(label),
                if (trailing != null) ...[const SizedBox(width: 8), Icon(trailing, size: 18)],
              ],
            ),
    );
  }
}

/// Small banner shown when the app is offline / sync failed.
class SyncBanner extends StatelessWidget {
  const SyncBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
