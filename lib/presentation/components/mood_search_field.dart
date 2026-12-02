import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class MoodSearchField extends StatefulWidget {
  const MoodSearchField({
    required this.hint,
    required this.onChanged,
    super.key,
    this.controller,
    this.autofocus = false,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final bool autofocus;

  @override
  State<MoodSearchField> createState() => _MoodSearchFieldState();
}

class _MoodSearchFieldState extends State<MoodSearchField> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    final focused = _focusNode.hasFocus;

    // `.m-search`: the visible capsule is 38px high, while this transparent
    // outer box preserves a 44px touch target.
    return SizedBox(
      height: MoodLayoutTokens.minTapTarget,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _focusNode.requestFocus,
        child: Align(
          alignment: Alignment.topCenter,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 38,
            padding: const EdgeInsets.only(left: 16, right: 6),
            decoration: BoxDecoration(
              color: tokens.accent,
              borderRadius: BorderRadius.circular(999),
              boxShadow: focused
                  ? [BoxShadow(color: tokens.active, spreadRadius: 2)]
                  : null,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    autofocus: widget.autofocus,
                    onChanged: widget.onChanged,
                    textInputAction: TextInputAction.search,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: tokens.textPrimary,
                    ),
                    cursorColor: tokens.active,
                    decoration: InputDecoration.collapsed(
                      hintText: widget.hint,
                      hintStyle: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: tokens.textPrimary.withValues(alpha: 0.82),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(LucideIcons.search, size: 18, color: tokens.textPrimary),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
