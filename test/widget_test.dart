import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:txt_editor/app.dart';
import 'package:txt_editor/controllers/editor_controller.dart';
import 'package:txt_editor/models/editor_settings.dart';
import 'package:txt_editor/models/recent_file.dart';
import 'package:txt_editor/models/text_document.dart';
import 'package:txt_editor/services/draft_repository.dart';
import 'package:txt_editor/services/platform_bridge.dart';
import 'package:txt_editor/services/settings_repository.dart';

class _WidgetTestSettingsStore implements SettingsStore {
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

class _WidgetTestDraftStore implements DraftStore {
  @override
  Future<void> clearDraft() async {}

  @override
  Future<RecoveredDraft?> loadDraft() async => null;

  @override
  Future<void> saveDraft(TextDocument document, String text) async {}
}

class _WidgetTestPlatformBridge implements PlatformBridge {
  @override
  Future<PlatformSaveResult?> createDocument(
    String suggestedName,
    Uint8List bytes,
  ) async {
    return PlatformSaveResult(
      uri: 'content://docs/$suggestedName',
      name: suggestedName,
      size: bytes.length,
    );
  }

  @override
  Future<String> decodeBytes(
    Uint8List bytes,
    String charset, {
    bool reportErrors = false,
  }) async {
    return utf8.decode(bytes, allowMalformed: true);
  }

  @override
  Future<void> deleteAppFile(String name) async {}

  @override
  Future<Uint8List> encodeText(
    String text,
    String charset, {
    bool reportErrors = false,
  }) async {
    return Uint8List.fromList(utf8.encode(text));
  }

  @override
  Future<IncomingIntentPayload?> getInitialIntent() async => null;

  @override
  Stream<IncomingIntentPayload> get intentStream => const Stream.empty();

  @override
  Future<PlatformFilePayload?> openDocument() async => null;

  @override
  Future<String?> readAppFile(String name) async => null;

  @override
  Future<PlatformFilePayload> readDocument(String uri) async {
    throw const PlatformBridgeException('NOT_FOUND', 'Missing');
  }

  @override
  Future<PlatformSaveResult> saveDocument(String uri, Uint8List bytes) async {
    return PlatformSaveResult(
      uri: uri,
      name: uri.split('/').last,
      size: bytes.length,
    );
  }

  @override
  Future<void> setKeepScreenOn(bool enabled) async {}

  @override
  Future<void> shareFile(String fileName, Uint8List bytes) async {}

  @override
  Future<void> shareText(String text, {String? subject}) async {}

  @override
  Future<void> writeAppFile(String name, String content) async {}
}

void main() {
  EditorController createController() {
    return EditorController(
      platformBridge: _WidgetTestPlatformBridge(),
      settingsStore: _WidgetTestSettingsStore(),
      draftStore: _WidgetTestDraftStore(),
    );
  }

  testWidgets('renders mobile editor UI, edits text, and uses quick accessory bar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final controller = createController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(TxtEditorApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('未命名.txt'), findsOneWidget);
    expect(find.text('0 字'), findsOneWidget);
    expect(find.text('UTF-8'), findsOneWidget);
    expect(find.text('LF'), findsOneWidget);

    // Enter text in the main editor TextField
    final editorField = find.byType(TextField).first;
    await tester.enterText(editorField, '你好\n手机TXT');
    await tester.pumpAndSettle();

    expect(find.text('8 字'), findsOneWidget);
    expect(find.textContaining('/ 2'), findsOneWidget);

    // Tap quick pair button “”
    await tester.ensureVisible(find.text('“”'));
    await tester.tap(find.text('“”'));
    await tester.pumpAndSettle();
    expect(controller.textController.text, contains('“”'));

    // Tap Undo in quick accessory bar
    await tester.tap(find.byIcon(Icons.undo_rounded));
    await tester.pumpAndSettle();
    expect(controller.textController.text, '你好\n手机TXT');
  });

  testWidgets('toggles read mode and opens find/replace and settings sheets', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final controller = createController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(TxtEditorApp(controller: controller));
    await tester.pumpAndSettle();

    // Open Find panel
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '查找内容...'), findsOneWidget);

    // Close Find panel
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '查找内容...'), findsNothing);

    // Toggle Read Mode
    await tester.tap(find.byIcon(Icons.menu_book_outlined));
    await tester.pumpAndSettle();
    expect(find.text('阅读模式'), findsOneWidget);
    expect(find.text('“”'), findsNothing);

    // Open Encoding sheet from status bar
    await tester.tap(find.text('UTF-8'));
    await tester.pumpAndSettle();
    expect(find.text('编码与换行符'), findsOneWidget);
    await tester.tap(find.text('CRLF'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('CRLF'), findsOneWidget);

    // Open Drawer -> Settings -> switch to Warm Sepia theme
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑器设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('护眼米黄'));
    await tester.pumpAndSettle();
    expect(controller.settings.themePreset, EditorThemePreset.sepia);
  });
}
