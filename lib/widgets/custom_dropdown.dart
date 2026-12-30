import 'package:flutter/material.dart';

class CustomDropdownOption<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final Color? accentColor;

  const CustomDropdownOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.accentColor,
  });
}

/// Polished, mobile-responsive custom dropdown popover matching PharmaFind's UI.
class CustomDropdown<T> extends StatelessWidget {
  final T value;
  final List<CustomDropdownOption<T>> options;
  final ValueChanged<T> onChanged;
  final String? headerTitle;
  final String? headerSubtitle;
  final IconData? leadingIcon;
  final Color accentColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? textColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool expand;
  final String? labelText;

  const CustomDropdown({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.headerTitle,
    this.headerSubtitle,
    this.leadingIcon,
    this.accentColor = const Color(0xFF0F766E),
    this.backgroundColor,
    this.borderColor,
    this.textColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    this.borderRadius = 12,
    this.expand = true,
    this.labelText,
  });

  @override
  Widget build(BuildContext context) {
    final selected = options.firstWhere(
      (o) => o.value == value,
      orElse: () => options.first,
    );

    final bg = backgroundColor ?? Colors.white;
    final border = borderColor ?? const Color(0xFFCBD5E1);
    final fg = textColor ?? const Color(0xFF0F172A);

    final trigger = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (leadingIcon != null || selected.icon != null) ...[
            Icon(
              leadingIcon ?? selected.icon,
              size: 17,
              color: selected.accentColor ?? accentColor,
            ),
            const SizedBox(width: 8),
          ],
          if (expand)
            Expanded(
              child: Text(
                selected.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            )
          else
            Flexible(
              child: Text(
                selected.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          const SizedBox(width: 4),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: fg.withOpacity(0.75),
          ),
        ],
      ),
    );

    final button = PopupMenuButton<T>(
      tooltip: headerTitle ?? labelText ?? 'Select option',
      onSelected: onChanged,
      offset: const Offset(0, 44),
      elevation: 10,
      constraints: const BoxConstraints(
        minWidth: 220,
        maxWidth: 320,
        maxHeight: 360,
      ),
      color: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      itemBuilder: (context) {
        final items = <PopupMenuEntry<T>>[];
        if (headerTitle != null) {
          items.add(
            PopupMenuItem<T>(
              enabled: false,
              height: 46,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    headerTitle!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  if (headerSubtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      headerSubtitle!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
          items.add(const PopupMenuDivider(height: 1));
        }

        for (final option in options) {
          final isSelected = option.value == value;
          final itemAccent = option.accentColor ?? accentColor;
          items.add(
            PopupMenuItem<T>(
              value: option.value,
              height: option.subtitle != null ? 52 : 42,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected
                      ? itemAccent.withOpacity(0.08)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    if (option.icon != null) ...[
                      Icon(
                        option.icon,
                        size: 17,
                        color: isSelected ? itemAccent : const Color(0xFF64748B),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            option.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? itemAccent
                                  : const Color(0xFF1E293B),
                            ),
                          ),
                          if (option.subtitle != null) ...[
                            const SizedBox(height: 1),
                            Text(
                              option.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isSelected)
                      Icon(Icons.check_rounded, size: 17, color: itemAccent),
                  ],
                ),
              ),
            ),
          );
        }
        return items;
      },
      child: trigger,
    );

    if (labelText == null) return button;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          labelText!,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 6),
        button,
      ],
    );
  }
}
