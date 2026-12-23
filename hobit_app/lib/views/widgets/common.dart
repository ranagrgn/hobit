import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../core/screen_fit.dart';
import 'motion.dart';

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
              Icon(Icons.chevron_left, size: 20, color: context.colors.primary),
              Text(
                label,
                style: TextStyle(
                  color: context.colors.primary,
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
                icon: Icon(Icons.chevron_left, size: 26, color: context.colors.primary),
              ),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: context.fit(30, 22),
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.4,
                  color: context.colors.primary,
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
            style: TextStyle(fontSize: context.fit(13, 12), color: context.colors.textSecondary),
          ),
        ],
      ],
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding, this.color, this.borderColor});

  final Widget child;

  /// Defaults to 16, or 12 on a compact screen.
  final EdgeInsetsGeometry? padding;

  /// Defaults to the card colour.
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(context.fit(16, 12)),
      decoration: BoxDecoration(
        color: color ?? context.colors.card,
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
          color: context.colors.textPrimary,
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
          color: context.colors.textPrimary,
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
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: context.colors.onPrimary),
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
        color: context.colors.secondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.colors.border),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_outlined, size: 18, color: context.colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: TextStyle(fontSize: 12, color: context.colors.textPrimary)),
          ),
        ],
      ),
    );
  }
}

/// One choice in a row of choices, e.g. Weekly / Monthly / Once.
class SegmentTab extends StatelessWidget {
  const SegmentTab({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: context.fit(
            const EdgeInsets.symmetric(vertical: 12),
            const EdgeInsets.symmetric(vertical: 9),
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? context.colors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Bump(
            value: selected,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: selected ? context.colors.onPrimary : context.colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
