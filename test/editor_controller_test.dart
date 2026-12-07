import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:txt_editor/controllers/editor_controller.dart';
import 'package:txt_editor/models/editor_settings.dart';
import 'package:txt_editor/models/format_options.dart';
import 'package:txt_editor/models/recent_file.dart';
import 'package:txt_editor/models/text_document.dart';
import 'package:txt_editor/services/chinese_converter_service.dart';
import 'package:txt_editor/services/draft_repository.dart';
import 'package:txt_editor/services/platform_bridge.dart';
import 'package:txt_editor/services/settings_repository.dart';

class _InMemorySettingsStore implements SettingsStore {
  EditorSettings settings = const EditorSettings();
  List<RecentFile> recents = const [];

  @override
  Future<List<RecentFile>> loadRecentFiles() async => recents;

  @override
  Future<EditorSettings> loadSettings() async => settings;

  @override
  Future<void> saveRecentFiles(List<RecentFile> files) async {
    recents = files;
  }

  @override
  Future<void> saveSettings(EditorSettings next) async {
    settings = next;
  }
}

class _InMemoryDraftStore implements DraftStore {
  RecoveredDraft? draft;
  int clearCalls = 0;

  @override
  Future<void> clearDraft() async {
    clearCalls++;
    draft = null;
  }

  @override
  Future<RecoveredDraft?> loadDraft() async => draft;

  @override
  Future<void> saveDraft(TextDocument document, String text) async {
    draft = RecoveredDraft(
      title: document.title,
      uri: document.uri,
      text: text,
      encoding: document.encoding,
      lineEnding: document.lineEnding,
      isWritable: document.isWritable,
      savedAt: DateTime.now(),
    );
  }
}

class _FakePlatformBridge implements PlatformBridge {
  PlatformFilePayload? nextOpenPayload;
  IncomingIntentPayload? initialIntent;
  final StreamController<IncomingIntentPayload> intentController =
      StreamController<IncomingIntentPayload>.broadcast();
  final Map<String, Uint8List> savedFiles = {};
  final Map<String, PlatformFilePayload> readableFiles = {};
  String? lastCreatedName;
  bool keepScreenOn = false;

  @override
  Future<PlatformFilePayload?> openDocument() async => nextOpenPayload;

  @override
  Future<PlatformSaveResult?> createDocument(
    String suggestedName,
    Uint8List bytes,
  ) async {
    lastCreatedName = suggestedName;
    final uri = 'content://docs/$suggestedName';
    savedFiles[uri] = bytes;
    return PlatformSaveResult(
      uri: uri,
      name: suggestedName,
      size: bytes.length,
    );
  }

  @override
  Future<PlatformSaveResult> saveDocument(String uri, Uint8List bytes) async {
    savedFiles[uri] = bytes;
    return PlatformSaveResult(
      uri: uri,
      name: uri.split('/').last,
      size: bytes.length,
    );
  }

  @override
  Future<PlatformFilePayload> readDocument(String uri) async {
    final payload = readableFiles[uri];
    if (payload == null) {
      throw const PlatformBridgeException('NOT_FOUND', 'File missing');
    }
    return payload;
  }

  @override
  Future<String> decodeBytes(
    Uint8List bytes,
    String charset, {
    bool reportErrors = false,
  }) async {
    if (charset == 'GB18030' &&
        bytes.length == 4 &&
        bytes[0] == 0xD6 &&
        bytes[1] == 0xD0) {
      return '中文';
    }
    return utf8.decode(bytes, allowMalformed: !reportErrors);
  }

  @override
  Future<Uint8List> encodeText(
    String text,
    String charset, {
    bool reportErrors = false,
  }) async {
    return Uint8List.fromList(utf8.encode(text));
  }

  @override
  Future<IncomingIntentPayload?> getInitialIntent() async => initialIntent;

  @override
  Stream<IncomingIntentPayload> get intentStream => intentController.stream;

  @override
  bool get supportsRevealInFolder => false;

  @override
  bool get supportsFileShare => true;

  @override
  String? get shareTextFeedback => null;

  @override
  Future<bool> revealFile(String uri) async => false;

  @override
  Future<void> setKeepScreenOn(bool enabled) async {
    keepScreenOn = enabled;
  }

  @override
  Future<void> shareFile(String fileName, Uint8List bytes) async {}

  @override
  Future<void> shareText(String text, {String? subject}) async {}

  @override
  Future<void> deleteAppFile(String name) async {}

  @override
  Future<String?> readAppFile(String name) async => null;

  @override
  Future<void> writeAppFile(String name, String content) async {}
}

class _FakeChineseConverterService implements ChineseConverterService {
  TraditionalToSimplifiedVariant? lastVariant;
  Completer<String>? pendingCompleter;

  @override
  Future<String> convertToSimplified(
    String text, {
    TraditionalToSimplifiedVariant variant =
        TraditionalToSimplifiedVariant.standard,
  }) async {
    lastVariant = variant;
    if (pendingCompleter != null) {
      return pendingCompleter!.future;
    }
    return text
        .replaceAll('繁體', '繁体')
        .replaceAll('風起', '风起')
        .replaceAll('後記', '后记')
        .replaceAll('與', '与')
        .replaceAll('軟體', variant == TraditionalToSimplifiedVariant.taiwanWithPhrases ? '软件' : '软体');
  }

  @override
  void dispose() {}
}

void main() {
  group('EditorController', () {
    late _FakePlatformBridge bridge;
    late _InMemorySettingsStore settingsStore;
    late _InMemoryDraftStore draftStore;
    late _FakeChineseConverterService chineseConverter;
    late EditorController controller;

    setUp(() {
      bridge = _FakePlatformBridge();
      settingsStore = _InMemorySettingsStore();
      draftStore = _InMemoryDraftStore();
      chineseConverter = _FakeChineseConverterService();
      controller = EditorController(
        platformBridge: bridge,
        settingsStore: settingsStore,
        draftStore: draftStore,
        chineseConverterService: chineseConverter,
      );
    });

    tearDown(() {
      controller.dispose();
      bridge.intentController.close();
    });

    test('opens SAF file, preserves CRLF on save, and updates recent files', () async {
      bridge.nextOpenPayload = PlatformFilePayload(
        uri: 'content://docs/notes.txt',
        name: 'notes.txt',
        size: 12,
        isWritable: true,
        bytes: Uint8List.fromList(utf8.encode('hello\r\nworld')),
      );

      await controller.initialize();
      await controller.openDocumentFromPicker();

      expect(controller.document.title, 'notes.txt');
      expect(controller.document.lineEnding, LineEnding.crlf);
      expect(controller.textController.text, 'hello\nworld');
      expect(controller.document.isDirty, isFalse);
      expect(controller.recentFiles.length, 1);

      controller.textController.value = const TextEditingValue(
        text: 'hello\nflutter',
        selection: TextSelection.collapsed(offset: 13),
      );
      expect(controller.document.isDirty, isTrue);

      final saved = await controller.saveDocument();
      expect(saved, isTrue);
      expect(controller.document.isDirty, isFalse);
      expect(
        utf8.decode(bridge.savedFiles['content://docs/notes.txt']!),
        'hello\r\nflutter',
      );
    });

    test('read-only external file falls back to Save As on save', () async {
      bridge.initialIntent = IncomingIntentPayload(
        kind: IncomingIntentKind.file,
        file: PlatformFilePayload(
          uri: 'content://wechat/readme.txt',
          name: 'readme.txt',
          size: 5,
          isWritable: false,
          bytes: Uint8List.fromList(utf8.encode('hello')),
        ),
      );

      await controller.initialize();
      expect(controller.document.isReadOnlyFile, isTrue);
      expect(controller.textController.text, 'hello');

      await controller.saveDocument();
      expect(bridge.lastCreatedName, 'readme.txt');
      expect(controller.document.uri, 'content://docs/readme.txt');
      expect(controller.document.isReadOnlyFile, isFalse);
    });

    test('restores untitled draft automatically on startup', () async {
      draftStore.draft = RecoveredDraft(
        title: '临时笔记.txt',
        text: '未保存的一段文字',
        encoding: TextEncoding.utf8,
        lineEnding: LineEnding.lf,
        isWritable: true,
        savedAt: DateTime.now(),
      );

      await controller.initialize();
      expect(controller.document.title, '临时笔记.txt');
      expect(controller.textController.text, '未保存的一段文字');
      expect(controller.document.isDirty, isTrue);
    });

    test('holds backed-file recovery draft for user decision', () async {
      draftStore.draft = RecoveredDraft(
        title: 'novel.txt',
        uri: 'content://docs/novel.txt',
        text: '修改后的章节',
        encoding: TextEncoding.utf8,
        lineEnding: LineEnding.lf,
        isWritable: true,
        savedAt: DateTime.now(),
      );

      await controller.initialize();
      expect(controller.pendingRecoveryDraft, isNotNull);

      await controller.acceptPendingRecoveryDraft();
      expect(controller.pendingRecoveryDraft, isNull);
      expect(controller.textController.text, '修改后的章节');
      expect(controller.document.uri, 'content://docs/novel.txt');
    });

    test('supports quick pair wrapping, indent/outdent, and undo/redo', () async {
      await controller.initialize();
      controller.textController.value = const TextEditingValue(
        text: '重要提示',
        selection: TextSelection(baseOffset: 0, extentOffset: 4),
      );

      controller.wrapOrInsertPair('“', '”');
      expect(controller.textController.text, '“重要提示”');

      controller.undo();
      expect(controller.textController.text, '重要提示');

      controller.redo();
      expect(controller.textController.text, '“重要提示”');

      controller.textController.value = const TextEditingValue(
        text: 'line1\nline2',
        selection: TextSelection(baseOffset: 0, extentOffset: 11),
      );
      controller.insertIndent();
      expect(controller.textController.text, '  line1\n  line2');

      controller.outdentLines();
      expect(controller.textController.text, 'line1\nline2');
    });

    test('supports find, next/prev, replace current, and replace all', () async {
      await controller.initialize();
      controller.textController.value = const TextEditingValue(
        text: 'apple banana apple cherry apple',
        selection: TextSelection.collapsed(offset: 0),
      );

      controller.setFindPanelVisible(true);
      controller.updateSearchQuery('apple');
      expect(controller.searchMatches.length, 3);
      expect(controller.activeMatchIndex, 0);

      controller.nextMatch();
      expect(controller.activeMatchIndex, 1);

      controller.updateReplaceQuery('pear');
      controller.replaceCurrentMatch();
      expect(controller.textController.text, 'apple banana pear cherry apple');
      expect(controller.searchMatches.length, 2);

      final replaced = controller.replaceAllMatches();
      expect(replaced, 2);
      expect(controller.textController.text, 'pear banana pear cherry pear');
      expect(controller.searchMatches, isEmpty);
    });

    test('reopenWithEncoding re-decodes rawBytes cleanly', () async {
      bridge.nextOpenPayload = PlatformFilePayload(
        uri: 'content://docs/gbk.txt',
        name: 'gbk.txt',
        size: 4,
        isWritable: true,
        bytes: Uint8List.fromList([0xD6, 0xD0, 0xCE, 0xC4]),
      );

      await controller.initialize();
      await controller.openDocumentFromPicker();
      expect(controller.document.encoding, TextEncoding.gb18030);
      expect(controller.textController.text, '中文');

      // Re-decode explicitly as Latin-1 and back to GB18030
      await controller.reopenWithEncoding(TextEncoding.latin1);
      expect(controller.document.encoding, TextEncoding.latin1);
      expect(controller.textController.text, isNot('中文'));

      await controller.reopenWithEncoding(TextEncoding.gb18030);
      expect(controller.textController.text, '中文');
    });

    test('toggles read mode and updates keepScreenOn flag', () async {
      await controller.initialize();
      expect(controller.isReadMode, isFalse);

      controller.toggleReadMode();
      expect(controller.isReadMode, isTrue);
      expect(bridge.keepScreenOn, isTrue);

      controller.toggleReadMode();
      expect(controller.isReadMode, isFalse);
      expect(bridge.keepScreenOn, isFalse);
    });

    test('formats whole document and selection with undo support and persists options', () async {
      await controller.initialize();
      controller.textController.value = const TextEditingValue(
        text: '第一章 开始\n\n\n   一段混乱的文本   \n\n第二段',
        selection: TextSelection.collapsed(offset: 0),
      );

      final result = await controller.formatText(
        options: TextFormatOptions.fromPreset(FormatPreset.novelCompact),
      );
      expect(result.changed, isTrue);
      expect(
        controller.textController.text,
        '第一章 开始\n\u3000\u3000一段混乱的文本\n\u3000\u3000第二段',
      );
      expect(controller.document.isDirty, isTrue);
      expect(
        settingsStore.settings.formatOptions.spacing,
        ParagraphSpacing.compact,
      );

      // Undo restores exact messy text
      controller.undo();
      expect(
        controller.textController.text,
        '第一章 开始\n\n\n   一段混乱的文本   \n\n第二段',
      );

      // Selection-only formatting leaves surrounding lines untouched
      controller.textController.value = const TextEditingValue(
        text: '开头保留\n   选中第一行\n\n   选中第二行\n结尾保留',
        selection: TextSelection(baseOffset: 5, extentOffset: 20),
      );
      await controller.formatText(
        options: TextFormatOptions.fromPreset(FormatPreset.cleanPlainText),
        selectionOnly: true,
      );
      expect(
        controller.textController.text,
        '开头保留\n选中第一行\n\n选中第二行\n结尾保留',
      );
    });

    test('converts Traditional to Simplified for full doc, selection, and combined format with undo', () async {
      await controller.initialize();
      controller.textController.value = const TextEditingValue(
        text: '第一章 風起\n軟體與繁體文字',
        selection: TextSelection.collapsed(offset: 0),
      );

      final changed = await controller.convertTraditionalToSimplified(
        variant: TraditionalToSimplifiedVariant.taiwanWithPhrases,
      );
      expect(changed, isTrue);
      expect(controller.textController.text, '第一章 风起\n软件与繁体文字');
      expect(controller.document.isDirty, isTrue);

      controller.undo();
      expect(controller.textController.text, '第一章 風起\n軟體與繁體文字');

      // Selection-only conversion leaves unselected Traditional text untouched
      controller.textController.value = const TextEditingValue(
        text: '繁體保留 繁體轉換',
        selection: TextSelection(baseOffset: 5, extentOffset: 9),
      );
      await controller.convertTraditionalToSimplified();
      expect(controller.textController.text, '繁體保留 繁体轉換');

      // Combined format + Traditional-to-Simplified in one undoable step
      controller.textController.value = const TextEditingValue(
        text: '   後記   \n\n\n   繁體故事   ',
        selection: TextSelection.collapsed(offset: 0),
      );
      final combined = await controller.formatText(
        options: TextFormatOptions.fromPreset(FormatPreset.novelCompact)
            .copyWith(convertTraditionalToSimplified: true),
      );
      expect(combined.changed, isTrue);
      expect(controller.textController.text, '后记\n\u3000\u3000繁体故事');

      controller.undo();
      expect(controller.textController.text, '   後記   \n\n\n   繁體故事   ');
    });

    test('discards stale async conversion result when document changes in flight', () async {
      await controller.initialize();
      final completer = Completer<String>();
      chineseConverter.pendingCompleter = completer;

      controller.textController.value = const TextEditingValue(
        text: '舊繁體內容',
        selection: TextSelection.collapsed(offset: 0),
      );

      final future = controller.convertTraditionalToSimplified();
      expect(controller.isLoading, isTrue);

      // Simulate user editing or resetting the document before async finishes.
      controller.newBlankDocument();
      controller.textController.value = const TextEditingValue(
        text: '全新文档内容',
        selection: TextSelection.collapsed(offset: 0),
      );

      completer.complete('旧繁体内容');
      final changed = await future;
      expect(changed, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.textController.text, '全新文档内容');
    });

    test('discards stale async formatText result when document changes during conversion', () async {
      await controller.initialize();
      final completer = Completer<String>();
      chineseConverter.pendingCompleter = completer;

      controller.textController.value = const TextEditingValue(
        text: '   繁體舊正文   ',
        selection: TextSelection.collapsed(offset: 0),
      );

      final future = controller.formatText(
        options: TextFormatOptions.fromPreset(FormatPreset.novelCompact)
            .copyWith(convertTraditionalToSimplified: true),
      );
      expect(controller.isLoading, isTrue);

      controller.textController.value = const TextEditingValue(
        text: '用户已改写的新内容',
        selection: TextSelection.collapsed(offset: 0),
      );

      completer.complete('   繁体旧正文   ');
      final result = await future;
      expect(result.changed, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.textController.text, '用户已改写的新内容');
    });

    test('completes cleanly if controller is disposed while async conversion is in flight', () async {
      final completer = Completer<String>();
      final localConverter = _FakeChineseConverterService()
        ..pendingCompleter = completer;
      final localController = EditorController(
        platformBridge: bridge,
        settingsStore: settingsStore,
        draftStore: draftStore,
        chineseConverterService: localConverter,
      );
      await localController.initialize();
      localController.textController.value = const TextEditingValue(
        text: '繁體待轉換',
        selection: TextSelection.collapsed(offset: 0),
      );

      final future = localController.convertTraditionalToSimplified();
      localController.dispose();

      completer.complete('繁体待转换');
      final changed = await future;
      expect(changed, isFalse);
    });
  });
}
