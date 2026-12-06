import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:mood/application/reader/reader_engine.dart';
import 'package:mood/domain/entities/reader_settings.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

class ReaderSheetOverlay extends StatelessWidget {
  const ReaderSheetOverlay({
    required this.visible,
    required this.tokens,
    required this.animationDuration,
    required this.onDismiss,
    required this.child,
    super.key,
  });

  final bool visible;
  final ReaderThemeTokens tokens;
  final Duration animationDuration;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final maxSheetHeight = math.max(
      220.0,
      math.min(
        screenHeight * 0.85,
        screenHeight - keyboardInset - topInset - 16,
      ),
    );
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !visible,
        child: ExcludeSemantics(
          excluding: !visible,
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedOpacity(
                  opacity: visible ? 1 : 0,
                  duration: animationDuration,
                  child: Semantics(
                    button: true,
                    label: l10n.closeButton,
                    child: GestureDetector(
                      key: const Key('reader-sheet-scrim'),
                      onTap: onDismiss,
                      child: const ColoredBox(
                        color: ReaderThemeTokens.sheetScrim,
                      ),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedPadding(
                  padding: EdgeInsets.only(bottom: keyboardInset),
                  duration: animationDuration,
                  curve: Curves.easeOutCubic,
                  child: AnimatedSlide(
                    offset: visible ? Offset.zero : const Offset(0, 1),
                    duration: animationDuration,
                    curve: Curves.easeOutCubic,
                    child: Container(
                      width: double.infinity,
                      constraints: BoxConstraints(maxHeight: maxSheetHeight),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: tokens.textPrimary.withValues(alpha: 0.15),
                            blurRadius: 30,
                            offset: const Offset(0, -8),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
                      child: SingleChildScrollView(child: child),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReaderSheetTitle extends StatelessWidget {
  const ReaderSheetTitle(this.title, {required this.tokens, super.key});

  final String title;
  final ReaderThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: 'Literata',
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: tokens.textPrimary,
      ),
    );
  }
}

class TocSheetContent extends StatelessWidget {
  const TocSheetContent({
    required this.items,
    required this.currentChapterIndex,
    required this.currentChapterTitle,
    required this.tokens,
    required this.onItemTap,
    this.currentTocItemId,
    super.key,
  });

  final List<ReaderTocItem> items;
  final int currentChapterIndex;
  final String currentChapterTitle;
  final int? currentTocItemId;
  final ReaderThemeTokens tokens;
  final ValueChanged<ReaderTocItem> onItemTap;

  bool _isCurrent(int index, ReaderTocItem item) {
    // chapterIndex is a spine-section index, not a row in the flattened TOC.
    // Prefer the exact pre-order TOC id resolved by foliate; this is the only
    // reliable way to distinguish nested entries and duplicate labels.
    final resolvedId = currentTocItemId;
    if (resolvedId != null && items.any((entry) => entry.id != null)) {
      return item.id == resolvedId;
    }

    // Legacy engine fallback: never use label matching as an OR condition,
    // because duplicate chapter labels would light up several rows. Pick the
    // first exact label match as a single best-effort row; otherwise retain
    // the old index approximation, which is at least unambiguous.
    final wantedTitle = currentChapterTitle.trim();
    if (wantedTitle.isNotEmpty) {
      final firstTitleMatch = items.indexWhere(
        (entry) => entry.label.trim() == wantedTitle,
      );
      if (firstTitleMatch >= 0) {
        return index == firstTitleMatch;
      }
    }
    return index == currentChapterIndex;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReaderSheetTitle(l10n.readerTocTitle, tokens: tokens),
        const SizedBox(height: 18),
        if (items.isEmpty)
          MoodDashedBorder(
            color: tokens.border,
            radius: 14,
            width: 1,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
              child: Text(
                l10n.readerTocEmpty,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: tokens.textSecondary),
              ),
            ),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 390),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final item = items[index];
                final current = _isCurrent(index, item);
                final depth = item.depth.clamp(0, 4).toInt();
                final nested = depth > 0;
                final chapterNumber = nested
                    ? 0
                    : items
                          .take(index + 1)
                          .where((entry) => entry.depth == 0)
                          .length;
                return Semantics(
                  button: true,
                  label: item.label,
                  child: Material(
                    color: current
                        ? tokens.primary.withValues(alpha: 0.08)
                        : tokens.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      key: Key('reader-toc-row-$index'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onItemTap(item),
                      child: Container(
                        constraints: BoxConstraints(
                          minHeight: nested ? 50 : 58,
                        ),
                        padding: EdgeInsets.only(
                          left: 12 + depth * 14,
                          right: 12,
                          top: 10,
                          bottom: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: current ? tokens.primary : tokens.border,
                            width: current ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 30,
                              height: 30,
                              child: nested
                                  ? Stack(
                                      children: [
                                        Positioned(
                                          left: 8,
                                          top: 1,
                                          bottom: 1,
                                          child: Container(
                                            width: 1.5,
                                            color: current
                                                ? tokens.primary
                                                : tokens.border,
                                          ),
                                        ),
                                        Positioned(
                                          left: 5,
                                          top: 11,
                                          child: Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: current
                                                  ? tokens.primary
                                                  : tokens.textSecondary
                                                        .withValues(
                                                          alpha: 0.45,
                                                        ),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : Container(
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: tokens.primary,
                                        borderRadius: BorderRadius.circular(9),
                                      ),
                                      child: Text(
                                        '$chapterNumber',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.onAccent,
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                item.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: nested ? 'Inter' : 'Literata',
                                  fontSize: nested ? 14 : 15,
                                  fontWeight: nested
                                      ? FontWeight.w500
                                      : FontWeight.w600,
                                  color: nested
                                      ? tokens.textSecondary
                                      : tokens.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class ViewSheetContent extends StatelessWidget {
  const ViewSheetContent({
    required this.settings,
    required this.tokens,
    required this.appThemeId,
    required this.onFontSize,
    required this.onFontFamily,
    required this.onThemeKind,
    required this.onLineHeight,
    required this.onReadingMode,
    super.key,
  });

  final ReaderSettings settings;
  final ReaderThemeTokens tokens;
  final String appThemeId;
  final ValueChanged<double> onFontSize;
  final ValueChanged<ReaderFontFamily> onFontFamily;
  final ValueChanged<ReaderThemeKind> onThemeKind;
  final ValueChanged<ReaderLineHeight> onLineHeight;
  final ValueChanged<ReaderReadingMode> onReadingMode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Controls in this sheet are tinted with the pure tokens of the reader
    // theme itself (light/sepia/dark), not the app-theme-adapted variant:
    // the copper/slate application accents read as foreign inside the
    // reader's own warm palette.
    final controlTokens = ReaderThemeTokens.forKind(
      settings.themeKind,
      appThemeId: appThemeId,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReaderSheetTitle(l10n.readerViewTitle, tokens: tokens),
        const SizedBox(height: 18),
        Semantics(
          label: l10n.readerFontSizeLabel,
          child: Row(
            children: [
              Text(
                'А',
                style: TextStyle(
                  fontFamily: 'Literata',
                  fontSize: 14,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 6,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 12,
                    ),
                    activeTrackColor: controlTokens.primary,
                    inactiveTrackColor: controlTokens.border,
                    thumbColor: controlTokens.primary,
                    overlayColor: controlTokens.primary.withValues(alpha: 0.16),
                    activeTickMarkColor: controlTokens.onPrimary.withValues(
                      alpha: 0.7,
                    ),
                    inactiveTickMarkColor: controlTokens.textSecondary
                        .withValues(alpha: 0.45),
                  ),
                  child: Slider(
                    key: const Key('reader-font-size-slider'),
                    min: ReaderSettings.minFontSize,
                    max: ReaderSettings.maxFontSize,
                    divisions:
                        (ReaderSettings.maxFontSize -
                                ReaderSettings.minFontSize)
                            .round(),
                    value: settings.fontSize.clamp(
                      ReaderSettings.minFontSize,
                      ReaderSettings.maxFontSize,
                    ),
                    onChanged: onFontSize,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                'А',
                style: TextStyle(
                  fontFamily: 'Literata',
                  fontSize: 24,
                  color: tokens.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Semantics(
          label: l10n.readerFontFamilyLabel,
          child: Row(
            children: [
              for (final family in ReaderFontFamily.values) ...[
                _SheetChip(
                  key: Key('reader-font-family-${family.name}'),
                  label: family == ReaderFontFamily.system
                      ? l10n.readerFontSystemLabel
                      : family == ReaderFontFamily.literata
                      ? 'Literata'
                      : 'Inter',
                  fontFamily: switch (family) {
                    ReaderFontFamily.literata => 'Literata',
                    ReaderFontFamily.inter => 'Inter',
                    ReaderFontFamily.system => 'Georgia',
                  },
                  selected: settings.fontFamily == family,
                  tokens: controlTokens,
                  onTap: () => onFontFamily(family),
                ),
                if (family != ReaderFontFamily.values.last)
                  const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Semantics(
          label: l10n.readerThemeLabel,
          child: Row(
            children: [
              // Sepia is a powder-rose-only option: under the plain light/dark
              // app themes the reader offers just the matching light and dark.
              for (final kind in ReaderThemeKind.values.where(
                (kind) =>
                    kind != ReaderThemeKind.sepia ||
                    (appThemeId != 'ice' && appThemeId != 'blue-night'),
              )) ...[
                _ThemeSwatch(
                  key: Key('reader-theme-${kind.name}'),
                  label: switch (kind) {
                    ReaderThemeKind.light => l10n.readerThemeLight,
                    ReaderThemeKind.sepia => l10n.readerThemeSepia,
                    ReaderThemeKind.dark => l10n.readerThemeDark,
                  },
                  swatch: ReaderThemeTokens.forKind(
                    kind,
                    appThemeId: appThemeId,
                  ),
                  selected: settings.themeKind == kind,
                  tokens: controlTokens,
                  onTap: () => onThemeKind(kind),
                ),
                if (kind != ReaderThemeKind.values.last)
                  const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Semantics(
          label: l10n.readerLineHeightLabel,
          child: Row(
            children: [
              for (final height in ReaderLineHeight.values) ...[
                Expanded(
                  child: _SheetChip(
                    key: Key('reader-line-height-${height.name}'),
                    label: switch (height) {
                      ReaderLineHeight.tight => l10n.readerLineHeightTight,
                      ReaderLineHeight.normal => l10n.readerLineHeightNormal,
                      ReaderLineHeight.loose => l10n.readerLineHeightLoose,
                    },
                    selected: settings.lineHeight == height,
                    tokens: controlTokens,
                    onTap: () => onLineHeight(height),
                  ),
                ),
                if (height != ReaderLineHeight.values.last)
                  const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Semantics(
          label: l10n.readerReadingModeLabel,
          child: Row(
            children: [
              Expanded(
                child: _SheetChip(
                  key: const Key('reader-reading-mode-pages'),
                  label: l10n.readerReadingModePages,
                  selected: settings.readingMode == ReaderReadingMode.pages,
                  tokens: controlTokens,
                  onTap: () => onReadingMode(ReaderReadingMode.pages),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SheetChip(
                  key: const Key('reader-reading-mode-scroll'),
                  label: l10n.readerReadingModeScroll,
                  selected: settings.readingMode == ReaderReadingMode.scroll,
                  tokens: controlTokens,
                  onTap: () => onReadingMode(ReaderReadingMode.scroll),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SheetChip extends StatelessWidget {
  const _SheetChip({
    required this.label,
    required this.selected,
    required this.tokens,
    required this.onTap,
    this.fontFamily,
    super.key,
  });

  final String label;
  final bool selected;
  final ReaderThemeTokens tokens;
  final VoidCallback onTap;
  final String? fontFamily;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? tokens.primary : tokens.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? tokens.primary : tokens.border,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: selected ? tokens.onPrimary : tokens.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({
    required this.label,
    required this.swatch,
    required this.selected,
    required this.tokens,
    required this.onTap,
    super.key,
  });

  final String label;
  final ReaderThemeTokens swatch;
  final bool selected;
  final ReaderThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: swatch.background,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Container(
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? tokens.primary : tokens.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: swatch.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderThemeSwatchRow extends StatelessWidget {
  const ReaderThemeSwatchRow({
    required this.selected,
    required this.tokens,
    required this.appThemeId,
    required this.onThemeKind,
    super.key,
  });

  final ReaderThemeKind selected;
  final ReaderThemeTokens tokens;
  final String appThemeId;
  final ValueChanged<ReaderThemeKind> onThemeKind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.readerThemeLabel,
      child: Row(
        children: [
          for (final kind in ReaderThemeKind.values) ...[
            _ThemeSwatch(
              key: Key('reader-theme-${kind.name}'),
              label: switch (kind) {
                ReaderThemeKind.light => l10n.readerThemeLight,
                ReaderThemeKind.sepia => l10n.readerThemeSepia,
                ReaderThemeKind.dark => l10n.readerThemeDark,
              },
              swatch: ReaderThemeTokens.forKind(kind, appThemeId: appThemeId),
              selected: selected == kind,
              tokens: tokens,
              onTap: () => onThemeKind(kind),
            ),
            if (kind != ReaderThemeKind.values.last) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}
