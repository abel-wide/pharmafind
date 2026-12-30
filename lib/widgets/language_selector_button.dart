import 'package:flutter/material.dart';
import '../services/language_service.dart';

/// i18n Language selector popover matching the "Select language" card design.
class LanguageSelectorButton extends StatefulWidget {
  final bool compact;
  final bool darkSurface;

  const LanguageSelectorButton({
    super.key,
    this.compact = false,
    this.darkSurface = false,
  });

  @override
  State<LanguageSelectorButton> createState() => _LanguageSelectorButtonState();
}

class _LanguageSelectorButtonState extends State<LanguageSelectorButton> {
  static const Color _accent = Color(0xFF5E4DB2);
  static const Color _accentSoft = Color(0xFFF3F0FA);
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();
    final current = lang.currentLanguage;

    return PopupMenuButton<AppLanguage>(
      tooltip: lang.t('select_language'),
      offset: const Offset(0, 44),
      elevation: 10,
      color: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      constraints: const BoxConstraints(minWidth: 250, maxWidth: 270),
      onOpened: () => setState(() => _isOpen = true),
      onCanceled: () => setState(() => _isOpen = false),
      onSelected: (selected) {
        setState(() => _isOpen = false);
        lang.setLanguage(selected);
      },
      itemBuilder: (context) => [
        // Popover Header: Icon + "Select language" + "Choose your preferred language"
        PopupMenuItem<AppLanguage>(
          enabled: false,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.translate_rounded, color: _accent, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      lang.t('select_language'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      lang.t('choose_preferred_language'),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        // EN - English
        _buildLanguageOption(
          language: AppLanguage.english,
          isSelected: current == AppLanguage.english,
        ),
        // AM - አማርኛ
        _buildLanguageOption(
          language: AppLanguage.amharic,
          isSelected: current == AppLanguage.amharic,
        ),
        const PopupMenuDivider(height: 1),
        // Bottom-right active language footer
        PopupMenuItem<AppLanguage>(
          enabled: false,
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              current.displayName,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: _accent,
              ),
            ),
          ),
        ),
      ],
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 9 : 12,
          vertical: widget.compact ? 4 : 7,
        ),
        decoration: BoxDecoration(
          color: widget.darkSurface
              ? Colors.white.withValues(alpha: 0.12)
              : (_isOpen ? _accentSoft : Colors.white),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: widget.darkSurface
                ? Colors.white.withValues(alpha: 0.45)
                : _accent.withValues(alpha: 0.65),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              current.displayName,
              style: TextStyle(
                fontSize: widget.compact ? 11.5 : 13,
                fontWeight: FontWeight.w600,
                color: widget.darkSurface ? Colors.white : _accent,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              _isOpen ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
              size: widget.compact ? 16 : 18,
              color: widget.darkSurface ? Colors.white : _accent,
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<AppLanguage> _buildLanguageOption({
    required AppLanguage language,
    required bool isSelected,
  }) {
    return PopupMenuItem<AppLanguage>(
      value: language,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? _accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? _accent : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                language.badgeCode,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : const Color(0xFF475569),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                language.displayName,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? _accent : const Color(0xFF1E293B),
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_rounded, size: 18, color: _accent),
          ],
        ),
      ),
    );
  }
}
