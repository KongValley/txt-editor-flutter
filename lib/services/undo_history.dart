import 'package:flutter/services.dart';

class _HistoryEntry {
  const _HistoryEntry({
    required this.before,
    required this.after,
    required this.timestamp,
    required this.isSingleCharInsert,
    required this.isSingleCharDelete,
  });

  final TextEditingValue before;
  final TextEditingValue after;
  final DateTime timestamp;
  final bool isSingleCharInsert;
  final bool isSingleCharDelete;

  _HistoryEntry mergeWith(TextEditingValue nextAfter, DateTime nextTime) {
    return _HistoryEntry(
      before: before,
      after: nextAfter,
      timestamp: nextTime,
      isSingleCharInsert: isSingleCharInsert,
      isSingleCharDelete: isSingleCharDelete,
    );
  }
}

class TextUndoHistory {
  TextUndoHistory({this.maxEntries = 120});

  final int maxEntries;
  final List<_HistoryEntry> _undoStack = [];
  final List<_HistoryEntry> _redoStack = [];

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  int get undoCount => _undoStack.length;
  int get redoCount => _redoStack.length;

  void clear() {
    _undoStack.clear();
    _redoStack.clear();
  }

  void recordChange(
    TextEditingValue previous,
    TextEditingValue next, {
    bool forceNewStep = false,
    DateTime? now,
  }) {
    if (previous.text == next.text) return;

    final timestamp = now ?? DateTime.now();
    _redoStack.clear();

    final diff = next.text.length - previous.text.length;
    final isSingleCharInsert = !forceNewStep &&
        diff == 1 &&
        previous.selection.isCollapsed &&
        next.selection.isCollapsed &&
        next.selection.baseOffset == previous.selection.baseOffset + 1 &&
        !_isBreakChar(next.text[previous.selection.baseOffset]);

    final isSingleCharDelete = !forceNewStep &&
        diff == -1 &&
        previous.selection.isCollapsed &&
        next.selection.isCollapsed &&
        next.selection.baseOffset == previous.selection.baseOffset - 1;

    if (!forceNewStep && _undoStack.isNotEmpty) {
      final last = _undoStack.last;
      final elapsed = timestamp.difference(last.timestamp);
      if (elapsed <= const Duration(milliseconds: 800)) {
        if (isSingleCharInsert &&
            last.isSingleCharInsert &&
            last.after.selection.baseOffset == previous.selection.baseOffset) {
          _undoStack[_undoStack.length - 1] = last.mergeWith(next, timestamp);
          return;
        }
        if (isSingleCharDelete &&
            last.isSingleCharDelete &&
            last.after.selection.baseOffset == previous.selection.baseOffset) {
          _undoStack[_undoStack.length - 1] = last.mergeWith(next, timestamp);
          return;
        }
      }
    }

    _undoStack.add(
      _HistoryEntry(
        before: previous,
        after: next,
        timestamp: timestamp,
        isSingleCharInsert: isSingleCharInsert,
        isSingleCharDelete: isSingleCharDelete,
      ),
    );

    if (_undoStack.length > maxEntries) {
      _undoStack.removeAt(0);
    }
  }

  TextEditingValue? undo() {
    if (_undoStack.isEmpty) return null;
    final entry = _undoStack.removeLast();
    _redoStack.add(entry);
    return entry.before;
  }

  TextEditingValue? redo() {
    if (_redoStack.isEmpty) return null;
    final entry = _redoStack.removeLast();
    _undoStack.add(entry);
    return entry.after;
  }

  static bool _isBreakChar(String ch) {
    return ch == '\n' || ch == ' ' || ch == '\t';
  }
}
