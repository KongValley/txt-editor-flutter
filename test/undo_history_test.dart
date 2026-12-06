import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:txt_editor/services/undo_history.dart';

void main() {
  group('TextUndoHistory', () {
    TextEditingValue val(String text, int offset) {
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: offset),
      );
    }

    test('coalesces rapid single-character inserts into one undo step', () {
      final history = TextUndoHistory();
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);

      history.recordChange(val('', 0), val('a', 1), now: t0);
      history.recordChange(
        val('a', 1),
        val('ab', 2),
        now: t0.add(const Duration(milliseconds: 120)),
      );
      history.recordChange(
        val('ab', 2),
        val('abc', 3),
        now: t0.add(const Duration(milliseconds: 240)),
      );

      expect(history.undoCount, 1);

      final undone = history.undo();
      expect(undone?.text, '');
      expect(history.canUndo, isFalse);
      expect(history.canRedo, isTrue);

      final redone = history.redo();
      expect(redone?.text, 'abc');
      expect(redone?.selection.baseOffset, 3);
    });

    test('separates undo steps on newline or time gap and clears redo on edit', () {
      final history = TextUndoHistory();
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);

      history.recordChange(val('', 0), val('hi', 2), now: t0);
      history.recordChange(
        val('hi', 2),
        val('hi\n', 3),
        now: t0.add(const Duration(milliseconds: 100)),
      );
      history.recordChange(
        val('hi\n', 3),
        val('hi\nworld', 8),
        now: t0.add(const Duration(seconds: 2)),
      );

      expect(history.undoCount, 3);
      expect(history.undo()?.text, 'hi\n');
      expect(history.canRedo, isTrue);

      // New edit after undo clears redo stack
      history.recordChange(val('hi\n', 3), val('hi\n!', 4), now: t0.add(const Duration(seconds: 3)));
      expect(history.canRedo, isFalse);
    });

    test('respects maxEntries limit', () {
      final history = TextUndoHistory(maxEntries: 3);
      for (var i = 0; i < 5; i++) {
        history.recordChange(
          val('$i', 1),
          val('${i + 1}', 1),
          forceNewStep: true,
        );
      }
      expect(history.undoCount, 3);
    });
  });
}
