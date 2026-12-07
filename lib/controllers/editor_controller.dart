import 'dart:async';
import 'dart:isolate';
import 'package:flutter/material.dart';
import '../models/editor_settings.dart';
import '../models/format_options.dart';
import '../models/recent_file.dart';
import '../models/search_models.dart';
import '../models/text_document.dart';
import '../services/chinese_converter_service.dart';
import '../services/draft_repository.dart';
import '../services/platform_bridge.dart';
import '../services/platform_bridge_factory.dart';
import '../services/settings_repository.dart';
import '../services/text_analysis_service.dart';
import '../services/text_codec_service.dart';
import '../services/text_formatter_service.dart';
import '../services/undo_history.dart';

class SearchHighlightTextController extends TextEditingController {
  List<SearchMatch> highlightMatches = const [];
  int activeMatchIndex = -1;
  bool highlightVisible = false;
  Color matchBackgroundColor = const Color(0x55FBC02D);
  Color activeMatchBackgroundColor = const Color(0xAAF57F17);

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final isComposingActive = withComposing &&
        value.isComposingRangeValid &&
        !value.composing.isCollapsed;

    if (!highlightVisible ||
        highlightMatches.isEmpty ||
        highlightMatches.length > 2000 ||
        isComposingActive) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }

    final currentText = text;
    final children = <InlineSpan>[];
    var cursor = 0;

    for (var i = 0; i < highlightMatches.length; i++) {
      final match = highlightMatches[i];
      if (match.start < cursor || match.end > currentText.length) {
        continue;
      }
      if (match.start > cursor) {
        children.add(
          TextSpan(
            text: currentText.substring(cursor, match.start),
            style: style,
          ),
        );
      }
      final isCurrent = i == activeMatchIndex;
      children.add(
        TextSpan(
          text: currentText.substring(match.start, match.end),
          style: (style ?? const TextStyle()).copyWith(
            backgroundColor:
                isCurrent ? activeMatchBackgroundColor : matchBackgroundColor,
          ),
        ),
      );
      cursor = match.end;
    }

    if (cursor < currentText.length) {
      children.add(
        TextSpan(
          text: currentText.substring(cursor),
          style: style,
        ),
      );
    }

    return TextSpan(style: style, children: children);
  }
}

class EditorNotification {
  const EditorNotification({
    required this.message,
    this.isError = false,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final bool isError;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class EditorController extends ChangeNotifier {
  EditorController({
    List<String> initialArgs = const [],
    PlatformBridge? platformBridge,
    TextCodecService? codecService,
    SettingsStore? settingsStore,
    DraftStore? draftStore,
    ChineseConverterService? chineseConverterService,
  })  : _platformBridge = platformBridge ??
            createDefaultPlatformBridge(initialArgs: initialArgs),
        _settingsStore = settingsStore ?? SharedPrefsSettingsStore(),
        _ownsChineseConverter = chineseConverterService == null,
        _chineseConverterService =
            chineseConverterService ?? OpenCCChineseConverterService() {
    _codecService = codecService ?? TextCodecService(_platformBridge);
    _draftStore = draftStore ?? PlatformDraftStore(_platformBridge);
    textController.addListener(_onTextControllerChanged);
    _lastKnownValue = textController.value;
  }

  final PlatformBridge _platformBridge;
  late final TextCodecService _codecService;
  final SettingsStore _settingsStore;
  late final DraftStore _draftStore;
  final bool _ownsChineseConverter;
  final ChineseConverterService _chineseConverterService;

  final SearchHighlightTextController textController =
      SearchHighlightTextController();
  final TextUndoHistory _undoHistory = TextUndoHistory();

  EditorSettings _settings = const EditorSettings();
  TextDocument _document = const TextDocument(title: '未命名.txt');
  List<RecentFile> _recentFiles = const [];

  bool _isInitialized = false;
  bool _isLoading = false;
  bool _isReadMode = false;
  bool _isFindPanelVisible = false;
  bool _isReplaceExpanded = false;
  bool _isUpdatingProgrammatically = false;
  bool _isDisposed = false;
  int _documentMutationVersion = 0;

  TextEditingValue _lastKnownValue = TextEditingValue.empty;
  CursorPosition _cursorPosition = const CursorPosition(line: 1, column: 1);
  int _lineCount = 1;
  int _charCount = 0;

  String _searchQuery = '';
  String _replaceQuery = '';
  SearchOptions _searchOptions = const SearchOptions();
  List<SearchMatch> _searchMatches = const [];
  int _activeMatchIndex = -1;
  String? _searchError;

  RecoveredDraft? _pendingRecoveryDraft;
  IncomingIntentPayload? _pendingExternalIntent;
  Timer? _searchDebounce;
  Timer? _autosaveDebounce;
  StreamSubscription<IncomingIntentPayload>? _intentSubscription;

  final StreamController<EditorNotification> _notifications =
      StreamController<EditorNotification>.broadcast();
  final StreamController<int> _scrollToOffsetRequests =
      StreamController<int>.broadcast();

  EditorSettings get settings => _settings;
  TextDocument get document => _document;
  List<RecentFile> get recentFiles => _recentFiles;
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  bool get isReadMode => _isReadMode;
  bool get isFindPanelVisible => _isFindPanelVisible;
  bool get isReplaceExpanded => _isReplaceExpanded;
  bool get supportsRevealInFolder => _platformBridge.supportsRevealInFolder;
  bool get supportsFileShare => _platformBridge.supportsFileShare;
  bool get canUndo => _undoHistory.canUndo;
  bool get canRedo => _undoHistory.canRedo;
  CursorPosition get cursorPosition => _cursorPosition;
  int get lineCount => _lineCount;
  int get charCount => _charCount;
  String get searchQuery => _searchQuery;
  String get replaceQuery => _replaceQuery;
  SearchOptions get searchOptions => _searchOptions;
  List<SearchMatch> get searchMatches => _searchMatches;
  int get activeMatchIndex => _activeMatchIndex;
  String? get searchError => _searchError;
  RecoveredDraft? get pendingRecoveryDraft => _pendingRecoveryDraft;
  IncomingIntentPayload? get pendingExternalIntent => _pendingExternalIntent;
  Stream<EditorNotification> get notifications => _notifications.stream;
  Stream<int> get scrollToOffsetRequests => _scrollToOffsetRequests.stream;

  Future<void> initialize() async {
    if (_isInitialized) return;
    _isLoading = true;
    notifyListeners();

    try {
      _settings = await _settingsStore.loadSettings();
      if (_isDisposed) return;
      _recentFiles = await _settingsStore.loadRecentFiles();
      if (_isDisposed) return;

      _intentSubscription ??= _platformBridge.intentStream.listen(
        _handleLiveExternalIntent,
      );

      final initialIntent = await _platformBridge.getInitialIntent();
      if (_isDisposed) return;
      if (initialIntent != null) {
        await _applyIncomingIntent(initialIntent);
      } else if (_settings.autoSaveDraft) {
        final draft = await _draftStore.loadDraft();
        if (_isDisposed) return;
        if (draft != null) {
          if (draft.uri == null && draft.text.isNotEmpty) {
            _restoreDraftIntoEditor(draft);
            _emitNotice('已恢复上次未保存的草稿');
          } else if (draft.uri != null) {
            _pendingRecoveryDraft = draft;
          }
        }
      }
    } finally {
      _isInitialized = true;
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> acceptPendingRecoveryDraft() async {
    final draft = _pendingRecoveryDraft;
    if (draft == null || _isDisposed) return;
    _pendingRecoveryDraft = null;
    _restoreDraftIntoEditor(draft);
    _emitNotice('已恢复未保存修改');
    _safeNotify();
  }

  Future<void> discardPendingRecoveryDraft() async {
    _pendingRecoveryDraft = null;
    await _draftStore.clearDraft();
    if (_isDisposed) return;
    _safeNotify();
  }

  void _restoreDraftIntoEditor(RecoveredDraft draft) {
    _documentMutationVersion++;
    _undoHistory.clear();
    _setControllerValueProgrammatically(
      TextEditingValue(
        text: draft.text,
        selection: const TextSelection.collapsed(offset: 0),
      ),
    );
    _document = TextDocument(
      title: draft.title,
      uri: draft.uri,
      encoding: draft.encoding,
      lineEnding: draft.lineEnding,
      isWritable: draft.isWritable,
      isDirty: true,
    );
    _recomputeMetrics();
  }

  Future<void> _handleLiveExternalIntent(IncomingIntentPayload payload) async {
    if (_isDisposed) return;
    if (_document.isDirty) {
      _pendingExternalIntent = payload;
      _safeNotify();
      return;
    }
    await _applyIncomingIntent(payload);
  }

  Future<void> resolvePendingExternalIntent({required bool accept}) async {
    final intent = _pendingExternalIntent;
    _pendingExternalIntent = null;
    _safeNotify();
    if (accept && intent != null) {
      await _applyIncomingIntent(intent);
    }
  }

  Future<void> _applyIncomingIntent(IncomingIntentPayload payload) async {
    switch (payload.kind) {
      case IncomingIntentKind.file:
        final file = payload.file;
        if (file != null) {
          await _loadPayloadIntoEditor(file);
        }
        break;
      case IncomingIntentKind.sharedText:
        final sharedText = payload.sharedText ?? '';
        newBlankDocument();
        _applyProgrammaticEdit(
          TextEditingValue(
            text: TextCodecService.normalizeLineEndings(sharedText),
            selection: TextSelection.collapsed(
              offset: TextCodecService.normalizeLineEndings(sharedText).length,
            ),
          ),
          markDirty: sharedText.isNotEmpty,
          recordUndo: false,
        );
        _emitNotice('已接收分享文本');
        break;
      case IncomingIntentKind.error:
        _emitNotice(payload.errorMessage ?? '无法打开外部文件', isError: true);
        break;
    }
  }

  void newBlankDocument() {
    _documentMutationVersion++;
    _autosaveDebounce?.cancel();
    _searchDebounce?.cancel();
    _undoHistory.clear();
    _document = const TextDocument(title: '未命名.txt');
    _isReadMode = false;
    _platformBridge.setKeepScreenOn(false);
    _setControllerValueProgrammatically(TextEditingValue.empty);
    _recomputeMetrics();
    _clearSearchMatches();
    unawaited(_draftStore.clearDraft());
    _safeNotify();
  }

  Future<void> openDocumentFromPicker() async {
    if (_isDisposed) return;
    _isLoading = true;
    _safeNotify();
    try {
      final payload = await _platformBridge.openDocument();
      if (_isDisposed || payload == null) return;
      await _loadPayloadIntoEditor(payload);
    } on PlatformBridgeException catch (e) {
      _emitNotice(e.message, isError: true);
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> openRecentFile(RecentFile recent) async {
    if (_isDisposed) return;
    _isLoading = true;
    _safeNotify();
    try {
      final payload = await _platformBridge.readDocument(recent.uri);
      if (_isDisposed) return;
      await _loadPayloadIntoEditor(
        payload,
        preferredEncoding: recent.encoding,
      );
    } on PlatformBridgeException catch (e) {
      _emitNotice('无法打开「${recent.name}」：${e.message}', isError: true);
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> removeRecentFile(String uri) async {
    _recentFiles = _recentFiles.where((item) => item.uri != uri).toList();
    await _settingsStore.saveRecentFiles(_recentFiles);
    if (_isDisposed) return;
    _safeNotify();
  }

  Future<void> clearRecentFiles() async {
    _recentFiles = const [];
    await _settingsStore.saveRecentFiles(_recentFiles);
    if (_isDisposed) return;
    _safeNotify();
  }

  Future<void> _loadPayloadIntoEditor(
    PlatformFilePayload payload, {
    TextEncoding? preferredEncoding,
  }) async {
    final decoded = preferredEncoding != null && payload.bytes.isNotEmpty
        ? await _codecService.decodeBytesWithEncoding(
            payload.bytes,
            preferredEncoding,
          )
        : await _codecService.detectAndDecode(payload.bytes);
    if (_isDisposed) return;

    _documentMutationVersion++;
    _autosaveDebounce?.cancel();
    _undoHistory.clear();

    _document = TextDocument(
      title: payload.name,
      uri: payload.uri,
      encoding: decoded.encoding,
      lineEnding: decoded.lineEnding,
      isWritable: payload.isWritable,
      isDirty: false,
      rawBytes: payload.bytes,
      fileSizeBytes: payload.size,
      lastSavedAt: DateTime.now(),
    );

    _setControllerValueProgrammatically(
      TextEditingValue(
        text: decoded.text,
        selection: const TextSelection.collapsed(offset: 0),
      ),
    );
    _recomputeMetrics();
    _refreshSearchMatches();
    await _draftStore.clearDraft();
    if (_isDisposed) return;
    await _recordRecentFile(_document);
    if (_isDisposed) return;

    if (!payload.isWritable) {
      _emitNotice('已以只读方式打开（编辑后请使用「另存为」）');
    } else {
      _emitNotice('已打开 ${payload.name} (${decoded.encoding.label})');
    }
  }

  Future<bool> saveDocument() async {
    if (_isDisposed) return false;
    if (!_document.hasBackingFile || _document.isReadOnlyFile) {
      return saveDocumentAs();
    }

    final expectedVersion = _documentMutationVersion;
    _isLoading = true;
    _safeNotify();
    try {
      final bytes = await _codecService.encodeText(
        textController.text,
        _document.encoding,
        _document.lineEnding,
      );
      if (_isDisposed) return false;
      final saved = await _platformBridge.saveDocument(_document.uri!, bytes);
      if (_isDisposed) return false;
      final editedWhileSaving = _documentMutationVersion != expectedVersion;
      _document = _document.copyWith(
        title: saved.name.isNotEmpty ? saved.name : _document.title,
        isDirty: editedWhileSaving,
        rawBytes: bytes,
        fileSizeBytes: bytes.length,
        lastSavedAt: DateTime.now(),
      );
      if (!editedWhileSaving) {
        await _draftStore.clearDraft();
        if (_isDisposed) return false;
      }
      await _recordRecentFile(_document);
      if (_isDisposed) return false;
      _emitNotice('已保存 ${_document.title}');
      return true;
    } on PlatformBridgeException catch (e) {
      if (e.code == 'PERMISSION_DENIED') {
        _emitNotice('原路径无写入权限，请选择「另存为」', isError: true);
      } else {
        _emitNotice(e.message, isError: true);
      }
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<bool> saveDocumentAs({String? suggestedName}) async {
    if (_isDisposed) return false;
    final baseName = (suggestedName ?? _document.title).trim();
    final finalName = baseName.isEmpty
        ? '未命名.txt'
        : (baseName.contains('.') ? baseName : '$baseName.txt');

    final expectedVersion = _documentMutationVersion;
    _isLoading = true;
    _safeNotify();
    try {
      final bytes = await _codecService.encodeText(
        textController.text,
        _document.encoding,
        _document.lineEnding,
      );
      if (_isDisposed) return false;
      final created = await _platformBridge.createDocument(finalName, bytes);
      if (_isDisposed || created == null) return false;

      final editedWhileSaving = _documentMutationVersion != expectedVersion;
      _document = _document.copyWith(
        title: created.name.isNotEmpty ? created.name : finalName,
        uri: created.uri,
        isWritable: true,
        isDirty: editedWhileSaving,
        rawBytes: bytes,
        fileSizeBytes: bytes.length,
        lastSavedAt: DateTime.now(),
      );
      if (!editedWhileSaving) {
        await _draftStore.clearDraft();
        if (_isDisposed) return false;
      }
      await _recordRecentFile(_document);
      if (_isDisposed) return false;
      _emitNotice('已保存为 ${_document.title}');
      return true;
    } on PlatformBridgeException catch (e) {
      _emitNotice(e.message, isError: true);
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> reopenWithEncoding(TextEncoding encoding) async {
    if (_isDisposed) return;
    final rawBytes = _document.rawBytes;
    if (rawBytes == null) {
      _document = _document.copyWith(encoding: encoding);
      _safeNotify();
      return;
    }

    final expectedVersion = _documentMutationVersion;
    final decoded = await _codecService.decodeBytesWithEncoding(
      rawBytes,
      encoding,
    );
    if (_isDisposed || _documentMutationVersion != expectedVersion) return;

    _documentMutationVersion++;
    _undoHistory.clear();
    _document = _document.copyWith(
      encoding: decoded.encoding,
      lineEnding: decoded.lineEnding,
      isDirty: false,
    );
    _setControllerValueProgrammatically(
      TextEditingValue(
        text: decoded.text,
        selection: const TextSelection.collapsed(offset: 0),
      ),
    );
    _recomputeMetrics();
    _refreshSearchMatches();
    unawaited(_draftStore.clearDraft());
    await _recordRecentFile(_document);
    if (_isDisposed) return;
    _emitNotice('已使用 ${encoding.label} 重新解码');
    _safeNotify();
  }

  void convertEncoding(TextEncoding encoding) {
    if (_document.encoding == encoding) return;
    _document = _document.copyWith(
      encoding: encoding,
      isDirty: _document.hasBackingFile || textController.text.isNotEmpty,
    );
    _scheduleAutosave();
    _emitNotice('保存编码已切换为 ${encoding.label}');
    notifyListeners();
  }

  void changeLineEnding(LineEnding lineEnding) {
    if (_document.lineEnding == lineEnding) return;
    _document = _document.copyWith(
      lineEnding: lineEnding,
      isDirty: _document.hasBackingFile || textController.text.isNotEmpty,
    );
    _scheduleAutosave();
    _emitNotice('换行符已设为 ${lineEnding.label}');
    notifyListeners();
  }

  void renameTitle(String newTitle) {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    _document = _document.copyWith(title: trimmed);
    _scheduleAutosave();
    notifyListeners();
  }

  Future<void> shareCurrentText() async {
    try {
      await _platformBridge.shareText(
        textController.text,
        subject: _document.title,
      );
      final feedback = _platformBridge.shareTextFeedback;
      if (feedback != null) {
        _emitNotice(feedback);
      }
    } on PlatformBridgeException catch (e) {
      _emitNotice(e.message, isError: true);
    }
  }

  Future<void> revealInFolder() async {
    final uri = _document.uri;
    if (uri == null || uri.isEmpty) {
      _emitNotice('请先保存文件后查看所在文件夹');
      return;
    }
    final opened = await _platformBridge.revealFile(uri);
    if (!opened) {
      _emitNotice('无法打开文件所在文件夹', isError: true);
    }
  }

  Future<void> shareAsTxtFile() async {
    try {
      final bytes = await _codecService.encodeText(
        textController.text,
        _document.encoding,
        _document.lineEnding,
      );
      final name = _document.title.contains('.')
          ? _document.title
          : '${_document.title}.txt';
      await _platformBridge.shareFile(name, bytes);
    } on PlatformBridgeException catch (e) {
      _emitNotice(e.message, isError: true);
    }
  }

  void toggleReadMode() {
    _isReadMode = !_isReadMode;
    _platformBridge.setKeepScreenOn(
      _isReadMode && _settings.keepScreenOnInReadMode,
    );
    notifyListeners();
  }

  Future<void> updateSettings(EditorSettings nextSettings) async {
    if (_isDisposed) return;
    _settings = nextSettings;
    await _settingsStore.saveSettings(nextSettings);
    if (_isDisposed) return;
    await _platformBridge.setKeepScreenOn(
      _isReadMode && nextSettings.keepScreenOnInReadMode,
    );
    _safeNotify();
  }

  Future<void> adjustFontSize(double delta) async {
    final nextSize = (_settings.fontSize + delta).clamp(12.0, 28.0);
    if (nextSize == _settings.fontSize) return;
    await updateSettings(_settings.copyWith(fontSize: nextSize));
  }

  void undo() {
    final previous = _undoHistory.undo();
    if (previous == null) return;
    _applyProgrammaticEdit(
      previous,
      markDirty: true,
      recordUndo: false,
    );
    _scrollToOffsetRequests.add(previous.selection.baseOffset);
  }

  void redo() {
    final next = _undoHistory.redo();
    if (next == null) return;
    _applyProgrammaticEdit(
      next,
      markDirty: true,
      recordUndo: false,
    );
    _scrollToOffsetRequests.add(next.selection.baseOffset);
  }

  void insertTextAtCursor(String textToInsert) {
    if (_isReadMode) return;
    final value = textController.value;
    final selection = _normalizedSelection(value);
    final nextText = value.text.replaceRange(
      selection.start,
      selection.end,
      textToInsert,
    );
    final caret = selection.start + textToInsert.length;
    _applyProgrammaticEdit(
      TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: caret),
      ),
      markDirty: true,
      recordUndo: true,
      forceNewUndoStep: true,
    );
  }

  void wrapOrInsertPair(String open, String close) {
    if (_isReadMode) return;
    final value = textController.value;
    final selection = _normalizedSelection(value);
    final selected = value.text.substring(selection.start, selection.end);
    final replacement = '$open$selected$close';
    final nextText = value.text.replaceRange(
      selection.start,
      selection.end,
      replacement,
    );
    final caret = selected.isEmpty
        ? selection.start + open.length
        : selection.start + replacement.length;
    _applyProgrammaticEdit(
      TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: caret),
      ),
      markDirty: true,
      recordUndo: true,
      forceNewUndoStep: true,
    );
  }

  void insertIndent() {
    if (_isReadMode) return;
    final value = textController.value;
    final selection = _normalizedSelection(value);
    final indent = _settings.tabString;

    if (selection.isCollapsed) {
      insertTextAtCursor(indent);
      return;
    }

    final selectedSlice = value.text.substring(selection.start, selection.end);
    if (!selectedSlice.contains('\n')) {
      insertTextAtCursor(indent);
      return;
    }

    final lineStart = _findLineStart(value.text, selection.start);
    final block = value.text.substring(lineStart, selection.end);
    final lines = block.split('\n');
    final indented = lines.map((line) => '$indent$line').join('\n');
    final nextText = value.text.replaceRange(
      lineStart,
      selection.end,
      indented,
    );
    _applyProgrammaticEdit(
      TextEditingValue(
        text: nextText,
        selection: TextSelection(
          baseOffset: selection.start + indent.length,
          extentOffset: lineStart + indented.length,
        ),
      ),
      markDirty: true,
      recordUndo: true,
      forceNewUndoStep: true,
    );
  }

  void outdentLines() {
    if (_isReadMode) return;
    final value = textController.value;
    final selection = _normalizedSelection(value);
    final lineStart = _findLineStart(value.text, selection.start);
    final lineEnd = _findLineEnd(value.text, selection.end);
    final block = value.text.substring(lineStart, lineEnd);
    final lines = block.split('\n');

    var changed = false;
    final updatedLines = <String>[];
    for (final line in lines) {
      if (line.startsWith('\t')) {
        updatedLines.add(line.substring(1));
        changed = true;
      } else {
        var removeCount = 0;
        while (removeCount < _settings.tabWidth &&
            removeCount < line.length &&
            line.codeUnitAt(removeCount) == 0x20) {
          removeCount++;
        }
        if (removeCount > 0) changed = true;
        updatedLines.add(line.substring(removeCount));
      }
    }

    if (!changed) return;
    final updatedBlock = updatedLines.join('\n');
    final nextText = value.text.replaceRange(lineStart, lineEnd, updatedBlock);
    final nextOffset = (lineStart + updatedBlock.length).clamp(0, nextText.length);
    _applyProgrammaticEdit(
      TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: nextOffset),
      ),
      markDirty: true,
      recordUndo: true,
      forceNewUndoStep: true,
    );
  }

  void moveCursorBy(int delta) {
    final len = textController.text.length;
    final currentOffset = textController.selection.isValid
        ? textController.selection.extentOffset
        : len;
    final nextOffset = (currentOffset + delta).clamp(0, len);
    _setControllerValueProgrammatically(
      textController.value.copyWith(
        selection: TextSelection.collapsed(offset: nextOffset),
        composing: TextRange.empty,
      ),
    );
    _updateCursorOnly();
    _scrollToOffsetRequests.add(nextOffset);
  }

  void moveCursorToLineStart() {
    final text = textController.text;
    final offset = textController.selection.isValid
        ? textController.selection.extentOffset.clamp(0, text.length)
        : 0;
    final start = _findLineStart(text, offset);
    _setCursorOffset(start);
  }

  void moveCursorToLineEnd() {
    final text = textController.text;
    final offset = textController.selection.isValid
        ? textController.selection.extentOffset.clamp(0, text.length)
        : 0;
    final end = _findLineEnd(text, offset);
    _setCursorOffset(end);
  }

  void goToLine(int targetLine) {
    final offset = TextAnalysisService.offsetForLine(
      textController.text,
      targetLine,
    );
    _setCursorOffset(offset);
  }

  void _setCursorOffset(int offset) {
    final clamped = offset.clamp(0, textController.text.length);
    _setControllerValueProgrammatically(
      textController.value.copyWith(
        selection: TextSelection.collapsed(offset: clamped),
        composing: TextRange.empty,
      ),
    );
    _updateCursorOnly();
    _scrollToOffsetRequests.add(clamped);
  }

  void setFindPanelVisible(bool visible, {bool? expandReplace}) {
    if (expandReplace != null) {
      _isReplaceExpanded = expandReplace;
    }
    final visibilityChanged = _isFindPanelVisible != visible;
    _isFindPanelVisible = visible;
    textController.highlightVisible = visible;
    if (visible) {
      if (visibilityChanged) {
        final sel = _normalizedSelection(textController.value);
        if (!sel.isCollapsed && sel.end - sel.start <= 80) {
          final selected = textController.text.substring(sel.start, sel.end);
          if (!selected.contains('\n')) {
            _searchQuery = selected;
          }
        }
      }
      _refreshSearchMatches();
    } else {
      textController.highlightMatches = const [];
      textController.activeMatchIndex = -1;
    }
    notifyListeners();
  }

  void setReplaceExpanded(bool expanded) {
    if (_isReplaceExpanded == expanded) return;
    _isReplaceExpanded = expanded;
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _refreshSearchMatches(jumpToNearest: true);
    notifyListeners();
  }

  void updateReplaceQuery(String query) {
    _replaceQuery = query;
    notifyListeners();
  }

  void updateSearchOptions(SearchOptions options) {
    _searchOptions = options;
    _refreshSearchMatches(jumpToNearest: true);
    notifyListeners();
  }

  void nextMatch() {
    if (_searchMatches.isEmpty) return;
    _activeMatchIndex = (_activeMatchIndex + 1) % _searchMatches.length;
    _syncHighlightAndFocusMatch();
  }

  void previousMatch() {
    if (_searchMatches.isEmpty) return;
    _activeMatchIndex =
        (_activeMatchIndex - 1 + _searchMatches.length) % _searchMatches.length;
    _syncHighlightAndFocusMatch();
  }

  void replaceCurrentMatch() {
    if (_isReadMode || _searchMatches.isEmpty || _activeMatchIndex < 0) return;
    final match = _searchMatches[_activeMatchIndex];
    final currentText = textController.text;
    if (match.end > currentText.length) return;

    var replacementText = _replaceQuery;
    if (_searchOptions.useRegex) {
      final matchedSegment = currentText.substring(match.start, match.end);
      replacementText = TextAnalysisService.replaceAllMatches(
        matchedSegment,
        _searchQuery,
        _replaceQuery,
        _searchOptions,
      );
    }

    final nextText = currentText.replaceRange(
      match.start,
      match.end,
      replacementText,
    );
    final nextCaret = match.start + replacementText.length;

    _applyProgrammaticEdit(
      TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: nextCaret),
      ),
      markDirty: true,
      recordUndo: true,
      forceNewUndoStep: true,
    );

    _refreshSearchMatches(jumpToNearest: true);
  }

  int replaceAllMatches() {
    if (_isReadMode || _searchMatches.isEmpty) return 0;
    final count = _searchMatches.length;
    final nextText = TextAnalysisService.replaceAllMatches(
      textController.text,
      _searchQuery,
      _replaceQuery,
      _searchOptions,
    );
    if (nextText == textController.text) return 0;

    _applyProgrammaticEdit(
      TextEditingValue(
        text: nextText,
        selection: const TextSelection.collapsed(offset: 0),
      ),
      markDirty: true,
      recordUndo: true,
      forceNewUndoStep: true,
    );
    _refreshSearchMatches();
    _emitNotice('已替换 $count 处匹配');
    return count;
  }

  TextStatistics computeStatistics() {
    return TextAnalysisService.computeStatistics(textController.text);
  }

  bool get hasNonEmptySelection {
    final sel = textController.selection;
    return sel.isValid && !sel.isCollapsed;
  }

  Future<bool> convertTraditionalToSimplified({
    TraditionalToSimplifiedVariant? variant,
  }) async {
    if (_isDisposed || _isLoading) return false;
    final effectiveVariant = variant ?? _settings.chineseConversionVariant;
    if (variant != null && variant != _settings.chineseConversionVariant) {
      _settings = _settings.copyWith(chineseConversionVariant: variant);
      unawaited(_settingsStore.saveSettings(_settings));
    }

    final currentText = textController.text;
    if (currentText.isEmpty) {
      _emitNotice('当前文档为空，无需转换');
      return false;
    }

    final sel = _normalizedSelection(textController.value);
    final convertSlice = !sel.isCollapsed;
    final targetText = convertSlice
        ? currentText.substring(sel.start, sel.end)
        : currentText;

    final expectedVersion = _documentMutationVersion;
    _isLoading = true;
    _safeNotify();
    try {
      final converted = await _chineseConverterService.convertToSimplified(
        targetText,
        variant: effectiveVariant,
      );
      if (_isDisposed || _documentMutationVersion != expectedVersion) {
        return false;
      }
      if (converted == targetText) {
        _emitNotice('未检测到需要转换的繁体内容');
        return false;
      }

      final nextText = convertSlice
          ? currentText.replaceRange(sel.start, sel.end, converted)
          : converted;

      final nextSelection = convertSlice
          ? TextSelection(
              baseOffset: sel.start,
              extentOffset: sel.start + converted.length,
            )
          : TextSelection.collapsed(
              offset: sel.extentOffset.clamp(0, nextText.length),
            );

      _applyProgrammaticEdit(
        TextEditingValue(
          text: nextText,
          selection: nextSelection,
        ),
        markDirty: true,
        recordUndo: true,
        forceNewUndoStep: true,
      );

      _emitNotice(
        '已将${convertSlice ? '选中文本' : '全文'}转为简体（${effectiveVariant.label}）',
        actionLabel: '撤销',
        onAction: undo,
      );
      return true;
    } catch (e) {
      _emitNotice('繁转简失败：$e', isError: true);
      return false;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<TextFormatResult> formatText({
    TextFormatOptions? options,
    bool selectionOnly = false,
  }) async {
    const emptyResult = TextFormatResult(
      text: '',
      paragraphCount: 0,
      chapterCount: 0,
      mergedLinesCount: 0,
      removedBlankLinesCount: 0,
      changed: false,
    );
    if (_isDisposed || _isLoading) {
      return emptyResult;
    }

    final effectiveOptions = options ?? _settings.formatOptions;
    if (effectiveOptions != _settings.formatOptions) {
      _settings = _settings.copyWith(formatOptions: effectiveOptions);
      unawaited(_settingsStore.saveSettings(_settings));
    }

    final currentText = textController.text;
    if (currentText.isEmpty) {
      _emitNotice('当前文档为空，无需排版');
      return emptyResult;
    }

    final sel = _normalizedSelection(textController.value);
    final formatSlice = selectionOnly && !sel.isCollapsed;
    final targetText = formatSlice
        ? currentText.substring(sel.start, sel.end)
        : currentText;

    final expectedVersion = _documentMutationVersion;
    var workingText = targetText;
    var convertedToSimplified = false;
    final needsAsyncWork =
        effectiveOptions.convertTraditionalToSimplified ||
            workingText.length >= 20000;

    if (needsAsyncWork) {
      _isLoading = true;
      _safeNotify();
    }

    late final TextFormatResult rawResult;
    try {
      if (effectiveOptions.convertTraditionalToSimplified) {
        try {
          final converted = await _chineseConverterService.convertToSimplified(
            workingText,
            variant: _settings.chineseConversionVariant,
          );
          if (_isDisposed || _documentMutationVersion != expectedVersion) {
            return emptyResult;
          }
          convertedToSimplified = converted != workingText;
          workingText = converted;
        } catch (e) {
          _emitNotice('繁转简失败：$e', isError: true);
          return emptyResult;
        }
      }

      if (workingText.length >= 20000) {
        rawResult = await Isolate.run(
          () => TextFormatterService.format(workingText, effectiveOptions),
        );
        if (_isDisposed || _documentMutationVersion != expectedVersion) {
          return emptyResult;
        }
      } else {
        rawResult = TextFormatterService.format(workingText, effectiveOptions);
      }
    } finally {
      if (needsAsyncWork) {
        _isLoading = false;
        _safeNotify();
      }
    }

    final overallChanged = rawResult.text != targetText;
    final result = TextFormatResult(
      text: rawResult.text,
      paragraphCount: rawResult.paragraphCount,
      chapterCount: rawResult.chapterCount,
      mergedLinesCount: rawResult.mergedLinesCount,
      removedBlankLinesCount: rawResult.removedBlankLinesCount,
      changed: overallChanged,
    );

    if (!result.changed) {
      _emitNotice('文本格式已整洁，无需调整');
      return result;
    }

    final nextText = formatSlice
        ? currentText.replaceRange(sel.start, sel.end, result.text)
        : result.text;

    final nextSelection = formatSlice
        ? TextSelection(
            baseOffset: sel.start,
            extentOffset: sel.start + result.text.length,
          )
        : const TextSelection.collapsed(offset: 0);

    _applyProgrammaticEdit(
      TextEditingValue(
        text: nextText,
        selection: nextSelection,
      ),
      markDirty: true,
      recordUndo: true,
      forceNewUndoStep: true,
    );

    if (!formatSlice) {
      _scrollToOffsetRequests.add(0);
    }

    final details = <String>[
      if (convertedToSimplified) '已繁转简',
      '整理 ${result.paragraphCount} 段',
    ];
    if (result.chapterCount > 0) {
      details.add('${result.chapterCount} 章');
    }
    if (result.mergedLinesCount > 0) {
      details.add('合并 ${result.mergedLinesCount} 处断行');
    }
    if (result.removedBlankLinesCount > 0) {
      details.add('清理 ${result.removedBlankLinesCount} 空行');
    }

    _emitNotice(
      '排版完成：${details.join('，')}',
      actionLabel: '撤销',
      onAction: undo,
    );
    return result;
  }

  void _onTextControllerChanged() {
    if (_isUpdatingProgrammatically || _isDisposed) return;

    final current = textController.value;
    final textChanged = current.text != _lastKnownValue.text;
    final selectionChanged = current.selection != _lastKnownValue.selection;

    if (textChanged) {
      _documentMutationVersion++;
      _undoHistory.recordChange(_lastKnownValue, current);
      _document = _document.copyWith(isDirty: true);
      _recomputeMetrics();
      _scheduleSearchRefresh();
      _scheduleAutosave();
    } else if (selectionChanged) {
      _updateCursorOnly();
    }

    _lastKnownValue = current;
    if (textChanged || selectionChanged) {
      notifyListeners();
    }
  }

  void _applyProgrammaticEdit(
    TextEditingValue nextValue, {
    required bool markDirty,
    required bool recordUndo,
    bool forceNewUndoStep = false,
  }) {
    final previous = textController.value;
    if (recordUndo && previous.text != nextValue.text) {
      _undoHistory.recordChange(
        previous,
        nextValue,
        forceNewStep: forceNewUndoStep,
      );
    }

    if (previous.text != nextValue.text) {
      _documentMutationVersion++;
    }
    _setControllerValueProgrammatically(nextValue);

    if (markDirty && previous.text != nextValue.text) {
      _document = _document.copyWith(isDirty: true);
      _scheduleAutosave();
    }
    _recomputeMetrics();
    if (_isFindPanelVisible && _searchQuery.isNotEmpty) {
      _refreshSearchMatches();
    }
    notifyListeners();
  }

  void _setControllerValueProgrammatically(TextEditingValue value) {
    _isUpdatingProgrammatically = true;
    try {
      textController.value = value;
      _lastKnownValue = value;
    } finally {
      _isUpdatingProgrammatically = false;
    }
  }

  void _recomputeMetrics() {
    final text = textController.text;
    _charCount = text.length;
    _lineCount = TextAnalysisService.countLines(text);
    _updateCursorOnly();
  }

  void _updateCursorOnly() {
    final text = textController.text;
    final offset = textController.selection.isValid
        ? textController.selection.extentOffset
        : 0;
    _cursorPosition = TextAnalysisService.computeCursorPosition(text, offset);
  }

  void _scheduleSearchRefresh() {
    if (!_isFindPanelVisible || _searchQuery.isEmpty) return;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 160), () {
      if (_isDisposed) return;
      _refreshSearchMatches();
      notifyListeners();
    });
  }

  void _refreshSearchMatches({bool jumpToNearest = false}) {
    if (!_isFindPanelVisible || _searchQuery.isEmpty) {
      _clearSearchMatches();
      return;
    }

    final result = TextAnalysisService.findMatches(
      textController.text,
      _searchQuery,
      _searchOptions,
    );
    _searchError = result.errorMessage;
    _searchMatches = result.matches;

    if (_searchMatches.isEmpty) {
      _activeMatchIndex = -1;
    } else if (jumpToNearest || _activeMatchIndex < 0) {
      final caret = textController.selection.isValid
          ? textController.selection.start
          : 0;
      var index = _searchMatches.indexWhere((m) => m.start >= caret);
      if (index < 0) index = 0;
      _activeMatchIndex = index;
    } else if (_activeMatchIndex >= _searchMatches.length) {
      _activeMatchIndex = _searchMatches.length - 1;
    }

    textController.highlightVisible = _isFindPanelVisible;
    textController.highlightMatches = _searchMatches;
    textController.activeMatchIndex = _activeMatchIndex;

    if (jumpToNearest && _activeMatchIndex >= 0) {
      final match = _searchMatches[_activeMatchIndex];
      _scrollToOffsetRequests.add(match.start);
    }
  }

  void _clearSearchMatches() {
    _searchMatches = const [];
    _activeMatchIndex = -1;
    _searchError = null;
    textController.highlightMatches = const [];
    textController.activeMatchIndex = -1;
  }

  void _syncHighlightAndFocusMatch() {
    textController.activeMatchIndex = _activeMatchIndex;
    if (_activeMatchIndex >= 0 && _activeMatchIndex < _searchMatches.length) {
      final match = _searchMatches[_activeMatchIndex];
      _setControllerValueProgrammatically(
        textController.value.copyWith(
          selection: TextSelection(
            baseOffset: match.start,
            extentOffset: match.end,
          ),
          composing: TextRange.empty,
        ),
      );
      _updateCursorOnly();
      _scrollToOffsetRequests.add(match.start);
    }
    notifyListeners();
  }

  void _scheduleAutosave() {
    if (!_settings.autoSaveDraft) return;
    _autosaveDebounce?.cancel();
    _autosaveDebounce = Timer(const Duration(milliseconds: 800), () {
      if (_isDisposed) return;
      if (_document.isDirty) {
        unawaited(_draftStore.saveDraft(_document, textController.text));
      }
    });
  }

  Future<void> _recordRecentFile(TextDocument doc) async {
    final uri = doc.uri;
    if (uri == null || uri.isEmpty) return;

    final updated = [
      RecentFile(
        uri: uri,
        name: doc.title,
        encoding: doc.encoding,
        lastOpenedAt: DateTime.now(),
        sizeBytes: doc.fileSizeBytes,
      ),
      ..._recentFiles.where((item) => item.uri != uri),
    ];
    _recentFiles = updated.take(20).toList();
    await _settingsStore.saveRecentFiles(_recentFiles);
  }

  TextSelection _normalizedSelection(TextEditingValue value) {
    final len = value.text.length;
    if (!value.selection.isValid) {
      return TextSelection.collapsed(offset: len);
    }
    final start = value.selection.start.clamp(0, len);
    final end = value.selection.end.clamp(0, len);
    return TextSelection(baseOffset: start, extentOffset: end);
  }

  int _findLineStart(String text, int offset) {
    if (offset <= 0 || text.isEmpty) return 0;
    final idx = text.lastIndexOf('\n', offset - 1);
    return idx < 0 ? 0 : idx + 1;
  }

  int _findLineEnd(String text, int offset) {
    if (offset >= text.length) return text.length;
    final idx = text.indexOf('\n', offset);
    return idx < 0 ? text.length : idx;
  }

  void _emitNotice(
    String message, {
    bool isError = false,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (_isDisposed) return;
    _notifications.add(
      EditorNotification(
        message: message,
        isError: isError,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _searchDebounce?.cancel();
    _autosaveDebounce?.cancel();
    _intentSubscription?.cancel();
    if (_ownsChineseConverter) {
      _chineseConverterService.dispose();
    }
    textController.removeListener(_onTextControllerChanged);
    textController.dispose();
    _notifications.close();
    _scrollToOffsetRequests.close();
    super.dispose();
  }
}
