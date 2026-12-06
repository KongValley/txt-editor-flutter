import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../theme/editor_theme.dart';

class FindReplaceBar extends StatefulWidget {
  const FindReplaceBar({
    super.key,
    required this.controller,
  });

  final EditorController controller;

  @override
  State<FindReplaceBar> createState() => _FindReplaceBarState();
}

class _FindReplaceBarState extends State<FindReplaceBar> {
  final TextEditingController _findInput = TextEditingController();
  final TextEditingController _replaceInput = TextEditingController();
  final FocusNode _findFocus = FocusNode();
  bool _showReplace = false;

  @override
  void initState() {
    super.initState();
    _findInput.text = widget.controller.searchQuery;
    _replaceInput.text = widget.controller.replaceQuery;
    widget.controller.addListener(_syncFromController);
  }

  @override
  void didUpdateWidget(covariant FindReplaceBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncFromController);
      widget.controller.addListener(_syncFromController);
      _syncFromController();
    }
  }

  void _syncFromController() {
    if (!mounted) return;
    final query = widget.controller.searchQuery;
    if (_findInput.text != query && !_findFocus.hasFocus) {
      _findInput.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncFromController);
    _findInput.dispose();
    _replaceInput.dispose();
    _findFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        if (!widget.controller.isFindPanelVisible) {
          return const SizedBox.shrink();
        }

        final palette = context.editorPalette;
        final colorScheme = Theme.of(context).colorScheme;
        final matches = widget.controller.searchMatches;
        final active = widget.controller.activeMatchIndex;
        final options = widget.controller.searchOptions;
        final isReadMode = widget.controller.isReadMode;

        final countText = widget.controller.searchQuery.isEmpty
            ? ''
            : (matches.isEmpty ? '0/0' : '${active + 1}/${matches.length}');

        return Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          decoration: BoxDecoration(
            color: palette.chromeSurface,
            border: Border(
              bottom: BorderSide(color: palette.chromeBorder),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (!isReadMode)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: _showReplace ? '隐藏替换' : '展开替换',
                      icon: Icon(
                        _showReplace
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 20,
                      ),
                      onPressed: () {
                        setState(() => _showReplace = !_showReplace);
                      },
                    ),
                  Expanded(
                    child: TextField(
                      controller: _findInput,
                      focusNode: _findFocus,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: '查找内容...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        suffixText: countText,
                        suffixStyle: TextStyle(
                          fontSize: 12,
                          color: matches.isEmpty &&
                                  widget.controller.searchQuery.isNotEmpty
                              ? colorScheme.error
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onChanged: widget.controller.updateSearchQuery,
                      onSubmitted: (_) => widget.controller.nextMatch(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: '上一个',
                    icon: const Icon(Icons.keyboard_arrow_up_rounded),
                    onPressed:
                        matches.isEmpty ? null : widget.controller.previousMatch,
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: '下一个',
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    onPressed:
                        matches.isEmpty ? null : widget.controller.nextMatch,
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: '关闭查找',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () =>
                        widget.controller.setFindPanelVisible(false),
                  ),
                ],
              ),
              if (widget.controller.searchError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 6),
                  child: Text(
                    widget.controller.searchError!,
                    style: TextStyle(fontSize: 12, color: colorScheme.error),
                  ),
                ),
              if (_showReplace && !isReadMode) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const SizedBox(width: 32),
                    Expanded(
                      child: TextField(
                        controller: _replaceInput,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: '替换为...',
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onChanged: widget.controller.updateReplaceQuery,
                      ),
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      onPressed: matches.isEmpty
                          ? null
                          : widget.controller.replaceCurrentMatch,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: const Text('替换'),
                    ),
                    FilledButton.tonal(
                      onPressed: matches.isEmpty
                          ? null
                          : widget.controller.replaceAllMatches,
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: const Text('全部'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  _OptionChip(
                    label: '区分大小写 Aa',
                    selected: options.caseSensitive,
                    onSelected: (value) => widget.controller.updateSearchOptions(
                      options.copyWith(caseSensitive: value),
                    ),
                  ),
                  _OptionChip(
                    label: '全词匹配',
                    selected: options.wholeWord,
                    onSelected: (value) => widget.controller.updateSearchOptions(
                      options.copyWith(wholeWord: value),
                    ),
                  ),
                  _OptionChip(
                    label: '正则 .*',
                    selected: options.useRegex,
                    onSelected: (value) => widget.controller.updateSearchOptions(
                      options.copyWith(useRegex: value),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: onSelected,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}
