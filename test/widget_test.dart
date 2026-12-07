import 'dart:async';
import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:txt_editor/app.dart';
import 'package:txt_editor/controllers/editor_controller.dart';
import 'package:txt_editor/models/editor_settings.dart';
import 'package:txt_editor/models/recent_file.dart';
import 'package:txt_editor/models/text_document.dart';
import 'package:txt_editor/services/chinese_converter_service.dart';
import 'package:txt_editor/services/draft_repository.dart';
import 'package:txt_editor/services/platform_bridge.dart';
import 'package:txt_editor/services/settings_repository.dart';
import 'package:txt_editor/theme/editor_theme.dart';
import 'package:txt_editor/widgets/design_system.dart';
import 'package:txt_editor/widgets/desktop_title_bar.dart';
import 'package:txt_editor/widgets/desktop_toolbar.dart';
import 'package:txt_editor/widgets/dialogs.dart';
import 'package:txt_editor/widgets/find_replace_bar.dart';
import 'package:txt_editor/widgets/workspace_sidebar.dart';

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
  bool get supportsRevealInFolder => false;

  @override
  bool get supportsFileShare => true;

  @override
  String? get shareTextFeedback => null;

  @override
  Future<bool> revealFile(String uri) async => false;

  @override
  Future<void> setKeepScreenOn(bool enabled) async {}

  @override
  Future<void> shareFile(String fileName, Uint8List bytes) async {}

  @override
  Future<void> shareText(String text, {String? subject}) async {}

  @override
  Future<void> writeAppFile(String name, String content) async {}
}

class _WidgetTestChineseConverter implements ChineseConverterService {
  @override
  Future<String> convertToSimplified(
    String text, {
    TraditionalToSimplifiedVariant variant =
        TraditionalToSimplifiedVariant.standard,
  }) async {
    return text.replaceAll('繁體小說', '繁体小说').replaceAll('風起', '风起');
  }

  @override
  void dispose() {}
}

void main() {
  EditorController createController() {
    return EditorController(
      platformBridge: _WidgetTestPlatformBridge(),
      settingsStore: _WidgetTestSettingsStore(),
      draftStore: _WidgetTestDraftStore(),
      chineseConverterService: _WidgetTestChineseConverter(),
    );
  }

  testWidgets(
    'renders mobile editor UI, edits text, and uses quick accessory bar',
    (WidgetTester tester) async {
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
      await tester.pump(const Duration(seconds: 1));
      expect(controller.textController.text, '你好\n手机TXT');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'toggles read mode and opens find/replace and settings sheets',
    (WidgetTester tester) async {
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
      Navigator.of(tester.element(find.text('编辑器设置'))).pop();
      await tester.pumpAndSettle();
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'one-tap format sheet formats messy novel text and supports SnackBar undo',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final controller = createController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(TxtEditorApp(controller: controller));
      await tester.pumpAndSettle();

      final editorField = find.byType(TextField).first;
      await tester.enterText(editorField, '  第一章 初始  \n\n\n   正文段落   ');
      await tester.pumpAndSettle();

      // Tap 排版 in QuickAccessoryBar
      await tester.ensureVisible(find.text('排版'));
      await tester.tap(find.text('排版'));
      await tester.pumpAndSettle();

      expect(find.text('一键排版'), findsOneWidget);
      await tester.tap(find.text('立即一键排版'));
      await tester.pumpAndSettle();

      expect(
        controller.textController.text,
        '第一章 初始\n\n\u3000\u3000正文段落',
      );
      expect(find.text('撤销'), findsOneWidget);

      // Tap Undo action on SnackBar
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(
        controller.textController.text,
        '  第一章 初始  \n\n\n   正文段落   ',
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'renders desktop PC toolbar and supports keyboard shortcuts',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = createController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(TxtEditorApp(controller: controller));
      await tester.pumpAndSettle();

      // Desktop toolbar is shown, stretches full width, left-aligns items, and hides mobile bar.
      expect(find.text('一键排版'), findsOneWidget);
      expect(find.text('查找替换'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_hide_outlined), findsNothing);
      expect(tester.getSize(find.byType(DesktopToolbar)).width, 1280.0);
      expect(tester.getTopLeft(find.text('新建')).dx, lessThan(80.0));

      // Focus main editor
      final editorField = find.byType(TextField).first;
      await tester.tap(editorField);
      await tester.pumpAndSettle();

      // Ctrl+H opens Find & Replace expanded
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextField, '查找内容...'), findsOneWidget);
      expect(find.widgetWithText(TextField, '替换为...'), findsOneWidget);

      // Escape closes Find & Replace
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, '查找内容...'), findsNothing);

      // Ctrl+= adjusts font size up
      final beforeFontSize = controller.settings.fontSize;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.equal);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(controller.settings.fontSize, beforeFontSize + 1);

      // Click 繁→简 in desktop toolbar
      await tester.enterText(editorField, '繁體小說 風起');
      await tester.pumpAndSettle();
      await tester.tap(find.text('繁→简'));
      await tester.pumpAndSettle();
      expect(controller.textController.text, '繁体小说 风起');
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(controller.textController.text, '繁體小說 風起');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'taps 繁→简 on mobile accessory bar and supports undo',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final controller = createController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(TxtEditorApp(controller: controller));
      await tester.pumpAndSettle();

      final editorField = find.byType(TextField).first;
      await tester.enterText(editorField, '繁體小說');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('繁→简'));
      await tester.tap(find.text('繁→简'));
      await tester.pumpAndSettle();

      expect(controller.textController.text, '繁体小说');
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      expect(controller.textController.text, '繁體小說');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'renders custom desktop title bar, collapsible sidebar, and theme switcher',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = createController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(TxtEditorApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.byType(DesktopTitleBar), findsOneWidget);
      expect(find.byType(WorkspaceSidebar), findsOneWidget);

      // Toggle workspace sidebar closed and open via title bar icon
      await tester.tap(find.byIcon(Icons.view_sidebar_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(WorkspaceSidebar), findsNothing);

      await tester.tap(find.byIcon(Icons.view_sidebar_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(WorkspaceSidebar), findsOneWidget);

      // Cycle theme via custom title bar palette button
      final beforePreset = controller.settings.themePreset;
      await tester.tap(find.byIcon(Icons.palette_outlined));
      await tester.pumpAndSettle();
      expect(controller.settings.themePreset, isNot(beforePreset));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'disabled accent button renders muted foreground and ignores hover',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = createController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(TxtEditorApp(controller: controller));
      await tester.pumpAndSettle();

      controller.setFindPanelVisible(true, expandReplace: true);
      await tester.pumpAndSettle();

      final lightPalette =
          EditorTheme.paletteFor(EditorThemePreset.light, Brightness.light);
      final replaceAllFinder = find.widgetWithText(AppHoverButton, '全部');
      expect(replaceAllFinder, findsOneWidget);

      Container surfaceContainer() => tester.widget<Container>(
            find
                .descendant(
                  of: replaceAllFinder,
                  matching: find.byType(Container),
                )
                .first,
          );
      Text labelText() => tester.widget<Text>(
            find.descendant(of: replaceAllFinder, matching: find.byType(Text)),
          );

      expect(labelText().style?.color, lightPalette.textMuted.withValues(alpha: 0.55));
      expect(labelText().style?.color, isNot(lightPalette.accent));
      expect(
        (surfaceContainer().decoration as BoxDecoration).color,
        lightPalette.hoverSurface.withValues(alpha: 0.0),
      );

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      await mouse.moveTo(tester.getCenter(replaceAllFinder));
      await tester.pumpAndSettle();

      expect(labelText().style?.color, lightPalette.textMuted.withValues(alpha: 0.55));
      expect(
        (surfaceContainer().decoration as BoxDecoration).color,
        lightPalette.hoverSurface.withValues(alpha: 0.0),
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'button hover, press, dark danger contrast, segment hover, and hover reset work cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = createController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(TxtEditorApp(controller: controller));
      await tester.pumpAndSettle();

      final lightPalette =
          EditorTheme.paletteFor(EditorThemePreset.light, Brightness.light);
      final darkPalette =
          EditorTheme.paletteFor(EditorThemePreset.dark, Brightness.dark);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      // 1. AppHoverButton ('新建') hover, press, and global reset
      final newBtnFinder = find.widgetWithText(AppHoverButton, '新建');
      BoxDecoration newBtnDecoration() => tester
          .widget<Container>(
            find
                .descendant(of: newBtnFinder, matching: find.byType(Container))
                .first,
          )
          .decoration as BoxDecoration;

      expect(
        newBtnDecoration().color,
        lightPalette.hoverSurface.withValues(alpha: 0.0),
      );

      await mouse.moveTo(tester.getCenter(newBtnFinder));
      await tester.pumpAndSettle();
      expect(newBtnDecoration().color, lightPalette.hoverSurface);
      expect(newBtnDecoration().border?.top.color, lightPalette.chromeBorder);

      await mouse.down(tester.getCenter(newBtnFinder));
      await tester.pump();
      expect(newBtnDecoration().color, lightPalette.pressedSurface);

      await mouse.up();
      await tester.pump();
      expect(newBtnDecoration().color, lightPalette.hoverSurface);

      AppInteractionGuard.resetAll();
      await tester.pump();
      expect(
        newBtnDecoration().color,
        lightPalette.hoverSurface.withValues(alpha: 0.0),
      );

      // 2. Modal route opening resets hover state
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      await mouse.moveTo(tester.getCenter(newBtnFinder));
      await tester.pumpAndSettle();
      expect(newBtnDecoration().color, lightPalette.hoverSurface);

      await tester.tap(find.byIcon(Icons.tune_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('编辑器设置'), findsOneWidget);
      // While modal dialog covers the toolbar, underlying button hover is cleared
      expect(
        newBtnDecoration().color,
        lightPalette.hoverSurface.withValues(alpha: 0.0),
      );
      await mouse.moveTo(Offset.zero);
      Navigator.of(tester.element(find.text('编辑器设置'))).pop();
      await tester.pumpAndSettle();
      expect(
        newBtnDecoration().color,
        lightPalette.hoverSurface.withValues(alpha: 0.0),
      );

      // 3. Active AppIconAction (sidebar toggle) transitions to activeHoverSurface
      final sidebarToggleFinder =
          find.widgetWithIcon(AppIconAction, Icons.view_sidebar_outlined);
      BoxDecoration sidebarToggleDecoration() => tester
          .widget<Container>(
            find
                .descendant(
                  of: sidebarToggleFinder,
                  matching: find.byType(Container),
                )
                .first,
          )
          .decoration as BoxDecoration;

      expect(sidebarToggleDecoration().color, lightPalette.activeSurface);
      await mouse.moveTo(tester.getCenter(sidebarToggleFinder));
      await tester.pumpAndSettle();
      expect(sidebarToggleDecoration().color, lightPalette.activeHoverSurface);

      // 4. Unselected AppPillSegment ('阅读') transitions hoverSurface / pressedSurface
      final readTabContainerFinder = find
          .ancestor(
            of: find.text('阅读'),
            matching: find.byType(Container),
          )
          .first;
      BoxDecoration readTabDecoration() =>
          tester.widget<Container>(readTabContainerFinder).decoration
              as BoxDecoration;

      expect(
        readTabDecoration().color,
        lightPalette.hoverSurface.withValues(alpha: 0.0),
      );
      await mouse.moveTo(tester.getCenter(find.text('阅读')));
      await tester.pumpAndSettle();
      expect(readTabDecoration().color, lightPalette.hoverSurface);

      await mouse.down(tester.getCenter(find.text('阅读')));
      await tester.pump();
      expect(readTabDecoration().color, lightPalette.pressedSurface);
      await mouse.up();
      await tester.pumpAndSettle();

      // Switch back to 编辑
      await tester.tap(find.text('编辑'));
      await tester.pumpAndSettle();

      // 5. Dark mode Close button uses dangerSolid + white icon on hover
      await controller.updateSettings(
        const EditorSettings(themePreset: EditorThemePreset.dark),
      );
      await tester.pumpAndSettle();

      final closeBtnFinder =
          find.widgetWithIcon(AppIconAction, Icons.close_rounded);
      await mouse.moveTo(tester.getCenter(closeBtnFinder));
      await tester.pumpAndSettle();

      final closeDecoration = tester
          .widget<Container>(
            find
                .descendant(of: closeBtnFinder, matching: find.byType(Container))
                .first,
          )
          .decoration as BoxDecoration;
      final closeIcon = tester.widget<Icon>(
        find.descendant(of: closeBtnFinder, matching: find.byType(Icon)),
      );
      expect(closeDecoration.color, darkPalette.dangerSolid);
      expect(closeIcon.color, Colors.white);

      // 6. PopupMenuButton with AppMoreTrigger opens menu cleanly
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AppMoreTrigger));
      await tester.pumpAndSettle();
      expect(find.text('编辑器设置'), findsOneWidget);
      Navigator.of(tester.element(find.text('编辑器设置'))).pop();
      await tester.pumpAndSettle();
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'prompts unsaved changes on new file and close, and cycles cleanly from system theme',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = createController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(TxtEditorApp(controller: controller));
      await tester.pumpAndSettle();

      // Default themePreset is system; on light brightness, first tap switches directly to sepia.
      expect(controller.settings.themePreset, EditorThemePreset.system);
      await tester.tap(find.byIcon(Icons.palette_outlined));
      await tester.pumpAndSettle();
      expect(controller.settings.themePreset, EditorThemePreset.sepia);

      // Make document dirty and tap 新建 -> Cancel preserves text, 不保存 resets document.
      final editorField = find.byType(TextField).first;
      await tester.enterText(editorField, '未保存内容');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.text('新建'));
      await tester.pumpAndSettle();
      expect(find.text('尚未保存更改'), findsOneWidget);

      // Check semantic button flag on primary dialog button.
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pump();
        final saveNode = tester.getSemantics(
          find.widgetWithText(AppPrimaryButton, '保存'),
        );
        expect(saveNode.flagsCollection.isButton, isTrue);
      } finally {
        semanticsHandle.dispose();
      }

      await tester.tap(find.widgetWithText(AppGhostButton, '取消'));
      await tester.pumpAndSettle();
      expect(controller.textController.text, '未保存内容');

      await tester.tap(find.text('新建'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppGhostButton, '不保存'));
      await tester.pumpAndSettle();
      expect(controller.textController.text, isEmpty);

      // Test close interception when dirty + keyboard Tab / Enter cancellation on dialog.
      await tester.enterText(editorField, '待关闭修改');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('尚未保存更改'), findsOneWidget);

      // Tab to first focusable dialog button ('取消') and press Enter to cancel.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('尚未保存更改'), findsNothing);
      expect(controller.textController.text, '待关闭修改');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'dialogs dispose input controllers safely after exit animation and scroll on compact viewports',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = createController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(TxtEditorApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '第一行\n第二行\n第三行');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));

      // Go-to-line dialog
      final context = tester.element(find.byType(Scaffold));
      final lineFuture = showGoToLineDialog(
        context,
        currentLine: 1,
        maxLine: 3,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppPrimaryButton, '跳转'));
      await tester.pumpAndSettle();
      expect(await lineFuture, 1);

      // Rename dialog
      final renameFuture = showRenameTitleDialog(
        context,
        currentTitle: '未命名.txt',
      );
      await tester.pumpAndSettle();
      final dialogInput = find.descendant(
        of: find.byType(AppDialogFrame),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogInput, '新笔记.txt');
      await tester.tap(find.widgetWithText(AppPrimaryButton, '确定'));
      await tester.pumpAndSettle();
      expect(await renameFuture, '新笔记.txt');

      // Statistics dialog on compact 360x600 viewport (scrolls cleanly, zero overflow).
      final statsFuture = showStatisticsDialog(context, controller);
      await tester.pumpAndSettle();
      expect(find.text('文档统计与信息'), findsOneWidget);
      await tester.tap(find.widgetWithText(AppPrimaryButton, '关闭'));
      await tester.pumpAndSettle();
      await statsFuture;
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  test(
    'Windows EditorTheme resolves MiSans stack for theme and overlays',
    () {
      final windowsTheme = EditorTheme.build(
        EditorThemePreset.light,
        Brightness.light,
        targetPlatform: TargetPlatform.windows,
      );

      expect(windowsTheme.textTheme.bodyMedium?.fontFamily, 'MiSans');
      expect(
        windowsTheme.textTheme.bodyMedium?.fontFamilyFallback,
        containsAll(<String>[
          'Microsoft YaHei UI',
          'Segoe UI',
          'HarmonyOS Sans SC',
        ]),
      );
      expect(
        windowsTheme.popupMenuTheme.textStyle?.fontFamily,
        'MiSans',
      );
      expect(
        windowsTheme.tooltipTheme.textStyle?.fontFamily,
        'MiSans',
      );
      expect(windowsTheme.tooltipTheme.textStyle?.fontSize, 12);
      expect(
        windowsTheme.snackBarTheme.contentTextStyle?.fontFamily,
        'MiSans',
      );

      expect(EditorTheme.uiFontFamilyFor(TargetPlatform.android), isNull);
      expect(
        EditorTheme.monoFontFamilyFor(TargetPlatform.windows),
        'Cascadia Mono',
      );
      expect(EditorTheme.serifFontFamilyFor(TargetPlatform.windows), 'Georgia');
    },
  );

  testWidgets(
    'Windows desktop canvas resolves platform font families and crisp integer UI sizes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = createController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(TxtEditorApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        '第一行正文\n第二行测试 Cascadia Mono & MiSans',
      );
      await tester.pumpAndSettle();

      final theme = Theme.of(tester.element(find.byType(Scaffold)));
      expect(theme.textTheme.bodyMedium?.fontFamily, 'MiSans');

      TextField canvasField() => tester.widget<TextField>(find.byType(TextField).first);
      expect(canvasField().style?.fontFamily, 'MiSans');

      await controller.updateSettings(
        controller.settings.copyWith(fontFamily: EditorFontFamily.monospace),
      );
      await tester.pumpAndSettle();
      expect(canvasField().style?.fontFamily, 'Cascadia Mono');

      await controller.updateSettings(
        controller.settings.copyWith(fontFamily: EditorFontFamily.serif),
      );
      await tester.pumpAndSettle();
      expect(canvasField().style?.fontFamily, 'Georgia');

      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'DesktopTitleBar pins window controls flush right and centers mode segment across widths',
    (WidgetTester tester) async {
      final controller = createController();
      addTearDown(controller.dispose);
      addTearDown(tester.view.reset);

      Future<void> pumpAtSize(Size size, {required bool expectCentered}) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(TxtEditorApp(controller: controller));
        await tester.pumpAndSettle();

        final closeRect = tester.getRect(find.byTooltip('关闭'));
        expect(closeRect.right, closeTo(size.width - 6.0, 0.5));

        if (expectCentered) {
          final segmentRect = tester.getRect(find.byType(AppPillSegment<bool>));
          expect(
            (segmentRect.center.dx - size.width / 2).abs(),
            lessThanOrEqualTo(2.0),
          );
        }

        expect(tester.takeException(), isNull);
      }

      await pumpAtSize(const Size(1440, 860), expectCentered: true);
      await pumpAtSize(const Size(720, 600), expectCentered: true);
      await pumpAtSize(const Size(540, 600), expectCentered: false);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'FindReplaceBar match count badge stays compact and vertically centered inside find input',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = createController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(TxtEditorApp(controller: controller));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'MiSans 第一行\nMiSans 第二行',
      );
      await tester.pumpAndSettle();

      controller.setFindPanelVisible(true, expandReplace: true);
      await tester.pumpAndSettle();

      final findInput = find
          .descendant(
            of: find.byType(FindReplaceBar),
            matching: find.byType(TextField),
          )
          .first;
      await tester.enterText(findInput, 'MiSans');
      await tester.pumpAndSettle();

      final badgeFinder = find.byKey(const ValueKey('find_match_count_badge'));
      expect(badgeFinder, findsOneWidget);
      final countTextFinder = find.descendant(
        of: badgeFinder,
        matching: find.text('1/2'),
      );
      expect(countTextFinder, findsOneWidget);

      final inputRect = tester.getRect(findInput);
      final badgeRect = tester.getRect(badgeFinder);
      final textRect = tester.getRect(countTextFinder);

      expect(badgeRect.height, lessThan(inputRect.height - 6.0));
      expect((badgeRect.center.dy - inputRect.center.dy).abs(), lessThanOrEqualTo(1.5));
      expect((textRect.center.dy - badgeRect.center.dy).abs(), lessThanOrEqualTo(1.0));
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );
}
