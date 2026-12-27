import 'package:flutter/material.dart';
import '../../../core/theme/swap_colors.dart';

/// Small uppercase caption above a settings group.
class SettingsSectionTitle extends StatelessWidget {
  final String title;

  const SettingsSectionTitle(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: c.muted,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Rounded bordered box that stacks its children with hairline dividers.
class SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const SettingsGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.border),
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 52),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Settings row with leading icon, title/subtitle and either a switch
/// (when [switchValue] is given) or a trailing value + chevron.
class SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final bool? switchValue;
  final ValueChanged<bool>? onSwitchChanged;
  final VoidCallback? onTap;
  final Color? color;

  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.switchValue,
    this.onSwitchChanged,
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.swapColors;
    final tileColor = color ?? c.ink;
    final isSwitch = switchValue != null;

    Widget? trailing;
    if (isSwitch) {
      trailing = Switch(value: switchValue!, onChanged: onSwitchChanged);
    } else if (onTap != null || trailingText != null) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            Text(
              trailingText!,
              style: TextStyle(fontSize: 13, color: c.muted),
            ),
          if (onTap != null)
            Icon(Icons.chevron_right_rounded, color: c.subtle),
        ],
      );
    }

    return ListTile(
      leading: Icon(icon, size: 22, color: tileColor),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: tileColor,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: TextStyle(fontSize: 12.5, color: c.muted),
            ),
      trailing: trailing,
      horizontalTitleGap: 12,
      enabled: !isSwitch || onSwitchChanged != null,
      onTap: isSwitch
          ? (onSwitchChanged == null ? null : () => onSwitchChanged!(!switchValue!))
          : onTap,
    );
  }
}

/// Theme-aware monochrome switch colours for profile & preference screens.
SwitchThemeData buildMonochromeSwitchTheme(BuildContext context) {
  final c = context.swapColors;
  return SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected) ? c.onInk : null,
    ),
    trackColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected) ? c.ink : null,
    ),
    trackOutlineColor: WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.selected) ? c.ink : c.border,
    ),
  );
}
