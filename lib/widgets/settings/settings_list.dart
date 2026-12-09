import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Settings list that looks like the phone's own Settings app:
/// iOS — grouped inset sections, coloured icon squares, grey values and
/// chevrons, Cupertino switches; Android — Material 3 settings with coloured
/// section titles, plain rows with the value below the title, no chevrons.
/// The style follows `Theme.of(context).platform` (macOS uses the iOS look).
bool settingsUseIosStyle(BuildContext context) {
  final p = Theme.of(context).platform;
  return p == TargetPlatform.iOS || p == TargetPlatform.macOS;
}

/// Page background behind the sections (iOS grouped grey).
Color settingsBackground(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (settingsUseIosStyle(context)) {
    return dark ? Colors.black : const Color(0xFFF2F2F7);
  }
  return Theme.of(context).colorScheme.surface;
}

class SettingsSection extends StatelessWidget {
  final String? title;
  final String? footer;
  final List<Widget> children;

  const SettingsSection({super.key, this.title, this.footer, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = children.where((w) => w is! SizedBox).toList();
    if (rows.isEmpty) return const SizedBox.shrink();

    if (settingsUseIosStyle(context)) {
      final dark = theme.brightness == Brightness.dark;
      final secondary = dark ? const Color(0xFF8E8E93) : const Color(0xFF6D6D72);
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Text(
                  title!.toUpperCase(),
                  style: TextStyle(fontSize: 13, color: secondary, letterSpacing: -0.08),
                ),
              ),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ColoredBox(
                color: dark ? const Color(0xFF1C1C1E) : Colors.white,
                child: Column(
                  children: [
                    for (var i = 0; i < rows.length; i++) ...[
                      rows[i],
                      if (i < rows.length - 1)
                        Padding(
                          // Inset divider starts after the icon, like iOS.
                          padding: EdgeInsets.only(left: _hasIcon(rows[i + 1]) ? 59 : 16),
                          child: Divider(
                            height: 0.5,
                            thickness: 0.5,
                            color: dark ? const Color(0xFF38383A) : const Color(0xFFC6C6C8),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Text(footer!, style: TextStyle(fontSize: 13, color: secondary)),
              ),
          ],
        ),
      );
    }

    // Android / Material 3
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(72, 16, 16, 4),
              child: Text(
                title!,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ...rows,
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(72, 4, 16, 8),
              child: Text(
                footer!,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }

  static bool _hasIcon(Widget w) => w is SettingsTile && w.icon != null;
}

class SettingsTile extends StatelessWidget {
  final IconData? icon;

  /// iOS icon square colour (Android uses a plain grey icon).
  final Color iconColor;
  final String title;

  /// iOS: grey text on the right; Android: second line under the title.
  final String? value;

  /// Extra explanation; shown under the title on both styles.
  final String? subtitle;
  final VoidCallback? onTap;

  /// When set, the row is a switch (onTap toggles it).
  final bool? switchValue;
  final ValueChanged<bool>? onSwitchChanged;

  /// Red text, no icon decoration (sign out).
  final bool destructive;

  const SettingsTile({
    super.key,
    this.icon,
    this.iconColor = const Color(0xFF007AFF),
    required this.title,
    this.value,
    this.subtitle,
    this.onTap,
    this.switchValue,
    this.onSwitchChanged,
    this.destructive = false,
  });

  bool get _isSwitch => switchValue != null;

  @override
  Widget build(BuildContext context) =>
      settingsUseIosStyle(context) ? _ios(context) : _material(context);

  Widget _ios(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final secondary = dark ? const Color(0xFF8E8E93) : const Color(0xFF8A8A8E);
    final label = dark ? Colors.white : Colors.black;
    final enabled = onTap != null || (_isSwitch && onSwitchChanged != null);

    final Widget? trailing = _isSwitch
        ? CupertinoSwitch(
            value: switchValue!,
            activeTrackColor: CupertinoColors.systemGreen,
            onChanged: onSwitchChanged,
          )
        : destructive
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (value != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(
                        value!,
                        style: TextStyle(fontSize: 17, color: secondary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  if (onTap != null) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.arrow_forward_ios_rounded, size: 15, color: dark ? const Color(0xFF5A5A5E) : const Color(0xFFC4C4C7)),
                  ],
                ],
              );

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: _isSwitch
            ? (onSwitchChanged == null ? null : () => onSwitchChanged!(!switchValue!))
            : onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                if (icon != null && !destructive) ...[
                  Container(
                    width: 29,
                    height: 29,
                    decoration: BoxDecoration(color: iconColor, borderRadius: BorderRadius.circular(7)),
                    child: Icon(icon, size: 18, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: destructive ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          letterSpacing: -0.4,
                          color: destructive
                              ? CupertinoColors.systemRed
                              : (enabled || _isSwitch ? label : secondary),
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!, style: TextStyle(fontSize: 13, color: secondary)),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _material(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final second = [if (value != null) value!, if (subtitle != null) subtitle!].join('\n');
    final color = destructive ? scheme.error : null;

    final leading = icon == null
        ? (destructive ? Icon(Icons.logout, color: scheme.error) : const SizedBox(width: 24))
        : Icon(icon, color: destructive ? scheme.error : scheme.onSurfaceVariant);

    if (_isSwitch) {
      return SwitchListTile(
        secondary: leading,
        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
        title: Text(title),
        subtitle: second.isEmpty ? null : Text(second),
        value: switchValue!,
        onChanged: onSwitchChanged,
      );
    }
    return ListTile(
      leading: leading,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      minVerticalPadding: 12,
      title: Text(title, style: TextStyle(color: color)),
      subtitle: second.isEmpty ? null : Text(second),
      enabled: onTap != null,
      onTap: onTap,
    );
  }
}

/// One choice in [showSettingsPicker].
class SettingsOption<T> {
  final T value;
  final String label;
  const SettingsOption(this.value, this.label);
}

/// Choose one option the way the platform does: iOS action sheet with a
/// check mark on the current one; Android radio-button dialog.
Future<T?> showSettingsPicker<T>({
  required BuildContext context,
  required String title,
  required T current,
  required List<SettingsOption<T>> options,
  required String cancelLabel,
}) {
  if (settingsUseIosStyle(context)) {
    return showCupertinoModalPopup<T>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          for (final o in options)
            CupertinoActionSheetAction(
              isDefaultAction: o.value == current,
              onPressed: () => Navigator.pop(ctx, o.value),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: Text(o.label, overflow: TextOverflow.ellipsis)),
                  if (o.value == current) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.check_rounded, size: 20),
                  ],
                ],
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: Text(cancelLabel),
        ),
      ),
    );
  }
  return showDialog<T>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      contentPadding: const EdgeInsets.only(top: 12, bottom: 8),
      content: RadioGroup<T>(
        groupValue: current,
        onChanged: (v) => Navigator.pop(ctx, v),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final o in options)
              RadioListTile<T>(
                value: o.value,
                title: Text(o.label),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(cancelLabel))],
    ),
  );
}
