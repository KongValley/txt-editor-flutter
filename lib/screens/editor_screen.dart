import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/editor_controller.dart';
import '../models/recent_file.dart';
import '../services/desktop_window_service.dart';
import '../theme/editor_theme.dart';
import '../widgets/design_system.dart';
import '../widgets/desktop_title_bar.dart';
import '../widgets/desktop_toolbar.dart';
import '../widgets/dialogs.dart';
import '../widgets/editor_app_bar.dart';
import '../widgets/editor_canvas.dart';
import '../widgets/editor_drawer.dart';
import '../widgets/encoding_sheet.dart';
import '../widgets/find_replace_bar.dart';
import '../widgets/format_sheet.dart';
import '../widgets/quick_accessory_bar.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/status_bar.dart';
import '../widgets/workspace_sidebar.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({
    super.key,
    required this.controller,
  });

  final EditorController controller;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final FocusNode _editorFocusNode = FocusNode();
  StreamSubscription<EditorNotification>? _noticeSub;
  bool _isHandlingExternalPrompt = false;
  bool _isClosingWindow = false;
  bool _sidebarVisible = true;

  @override
  void initState() {
    super.initState();
    _noticeSub = widget.controller.notifications.listen(_showNotice);
    widget.controller.addListener(_checkExternalIntentPrompt);
    if (_isDesktopPlatform) {
      DesktopWindowService.setCloseHandler(_handleRequestCloseWindow);
    }
  }

  @override
  void didUpdateWidget(covariant EditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _noticeSub?.cancel();
      oldWidget.controller.removeListener(_checkExternalIntentPrompt);
      _noticeSub = widget.controller.notifications.listen(_showNotice);
      widget.controller.addListener(_checkExternalIntentPrompt);
    }
  }

  @override
  void dispose() {
    if (_isDesktopPlatform) {
      DesktopWindowService.setCloseHandler(null);
    }
    _noticeSub?.cancel();
    widget.controller.removeListener(_checkExternalIntentPrompt);
    _editorFocusNode.dispose();
    super.dispose();
  }

  void _showNotice(EditorNotification notice) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final palette = context.editorPalette;
    final desktop = isDesktopUi(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(notice.message),
        behavior: SnackBarBehavior.floating,
        width: desktop ? 420 : null,
        margin: desktop ? null : const EdgeInsets.fromLTRB(14, 0, 14, 12),
        duration: Duration(seconds: notice.onAction != null ? 4 : 2),
        backgroundColor: notice.isError ? palette.danger : null,
        action: notice.actionLabel != null && notice.onAction != null
            ? SnackBarAction(
                label: notice.actionLabel!,
                onPressed: notice.onAction!,
              )
            : null,
      ),
    );
  }

  Future<void> _checkExternalIntentPrompt() async {
    if (!mounted ||
        _isHandlingExternalPrompt ||
        widget.controller.pendingExternalIntent == null) {
      return;
    }
    _isHandlingExternalPrompt = true;
    try {
      final accept = await showConfirmDialog(
        context,
        title: '打开外部文件',
        message:
            '当前文档「${widget.controller.document.title}」有未保存修改。是否放弃当前修改并打开新文件？',
        confirmLabel: '放弃并打开',
        isDestructive: true,
      );
      await widget.controller.resolvePendingExternalIntent(accept: accept);
    } finally {
      _isHandlingExternalPrompt = false;
    }
  }

  Future<bool> _confirmLeaveDirtyDocument() async {
    if (!widget.controller.document.isDirty) return true;
    final choice = await showUnsavedChangesDialog(
      context,
      fileTitle: widget.controller.document.title,
    );
    switch (choice) {
      case UnsavedChangesChoice.save:
        return widget.controller.saveDocument();
      case UnsavedChangesChoice.discard:
        return true;
      case UnsavedChangesChoice.cancel:
        return false;
    }
  }

  Future<void> _handleRequestCloseWindow() async {
    if (_isClosingWindow) return;
    _isClosingWindow = true;
    try {
      final shouldClose = await _confirmLeaveDirtyDocument();
      if (shouldClose && mounted) {
        await DesktopWindowService.close();
      }
    } finally {
      _isClosingWindow = false;
    }
  }

  Future<void> _handleNewFile() async {
    if (!await _confirmLeaveDirtyDocument()) return;
    widget.controller.newBlankDocument();
  }

  Future<void> _handleOpenFile() async {
    if (!await _confirmLeaveDirtyDocument()) return;
    await widget.controller.openDocumentFromPicker();
  }

  Future<void> _handleOpenRecent(RecentFile file) async {
    if (!await _confirmLeaveDirtyDocument()) return;
    await widget.controller.openRecentFile(file);
  }

  Future<void> _handleRenameTitle() async {
    final renamed = await showRenameTitleDialog(
      context,
      currentTitle: widget.controller.document.title,
    );
    if (renamed != null) {
      widget.controller.renameTitle(renamed);
    }
  }

  Future<void> _handleGoToLine() async {
    final targetLine = await showGoToLineDialog(
      context,
      currentLine: widget.controller.cursorPosition.line,
      maxLine: widget.controller.lineCount,
    );
    if (targetLine != null) {
      widget.controller.goToLine(targetLine);
      if (!widget.controller.isReadMode) {
        _editorFocusNode.requestFocus();
      }
    }
  }

  void _openEncodingSheet() {
    showAppPanel<void>(
      context: context,
      builder: (context) =>
          EncodingAndLineEndingSheet(controller: widget.controller),
    );
  }

  void _openFormatSheet() {
    showAppPanel<void>(
      context: context,
      builder: (context) => OneTapFormatSheet(controller: widget.controller),
    );
  }

  void _openSettingsSheet() {
    showAppPanel<void>(
      context: context,
      builder: (context) => EditorSettingsSheet(controller: widget.controller),
    );
  }

  Future<void> _handleMenuAction(EditorMenuAction action) async {
    switch (action) {
      case EditorMenuAction.newFile:
        await _handleNewFile();
        break;
      case EditorMenuAction.openFile:
        await _handleOpenFile();
        break;
      case EditorMenuAction.saveAs:
        await widget.controller.saveDocumentAs();
        break;
      case EditorMenuAction.oneTapFormat:
        _openFormatSheet();
        break;
      case EditorMenuAction.traditionalToSimplified:
        await widget.controller.convertTraditionalToSimplified();
        break;
      case EditorMenuAction.encoding:
        _openEncodingSheet();
        break;
      case EditorMenuAction.findReplace:
        widget.controller.setFindPanelVisible(true);
        break;
      case EditorMenuAction.goToLine:
        await _handleGoToLine();
        break;
      case EditorMenuAction.statistics:
        await showStatisticsDialog(context, widget.controller);
        break;
      case EditorMenuAction.shareText:
        await widget.controller.shareCurrentText();
        break;
      case EditorMenuAction.shareFile:
        await widget.controller.shareAsTxtFile();
        break;
      case EditorMenuAction.revealInFolder:
        await widget.controller.revealInFolder();
        break;
      case EditorMenuAction.settings:
        _openSettingsSheet();
        break;
    }
  }

  bool get _isDesktopPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final isDesktop = _isDesktopPlatform;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final showDesktopSidebar =
        isDesktop && _sidebarVisible && screenWidth >= 880;
    final palette = context.editorPalette;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final canPopDirectly =
            !controller.isFindPanelVisible && !controller.document.isDirty;

        final editorColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (controller.isLoading)
              LinearProgressIndicator(
                minHeight: 2,
                color: palette.accent,
                backgroundColor: palette.accentSoft,
              ),
            if (controller.pendingRecoveryDraft != null)
              _DraftRecoveryBanner(
                title: controller.pendingRecoveryDraft!.title,
                onRestore: controller.acceptPendingRecoveryDraft,
                onDiscard: controller.discardPendingRecoveryDraft,
              ),
            FindReplaceBar(controller: controller),
            Expanded(
              child: EditorCanvas(
                controller: controller,
                focusNode: _editorFocusNode,
              ),
            ),
          ],
        );

        return CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
              unawaited(controller.saveDocument());
            },
            const SingleActivator(
              LogicalKeyboardKey.keyS,
              control: true,
              shift: true,
            ): () {
              unawaited(controller.saveDocumentAs());
            },
            const SingleActivator(LogicalKeyboardKey.keyO, control: true): () {
              unawaited(_handleOpenFile());
            },
            const SingleActivator(LogicalKeyboardKey.keyN, control: true): () {
              unawaited(_handleNewFile());
            },
            const SingleActivator(LogicalKeyboardKey.keyF, control: true): () {
              controller.setFindPanelVisible(true, expandReplace: false);
            },
            const SingleActivator(LogicalKeyboardKey.keyH, control: true): () {
              controller.setFindPanelVisible(true, expandReplace: true);
            },
            const SingleActivator(LogicalKeyboardKey.keyG, control: true): () {
              unawaited(_handleGoToLine());
            },
            const SingleActivator(
              LogicalKeyboardKey.keyF,
              control: true,
              shift: true,
            ): _openFormatSheet,
            const SingleActivator(
              LogicalKeyboardKey.keyT,
              control: true,
              shift: true,
            ): () {
              unawaited(controller.convertTraditionalToSimplified());
            },
            const SingleActivator(LogicalKeyboardKey.equal, control: true): () {
              unawaited(controller.adjustFontSize(1));
            },
            const SingleActivator(LogicalKeyboardKey.numpadAdd, control: true):
                () {
              unawaited(controller.adjustFontSize(1));
            },
            const SingleActivator(LogicalKeyboardKey.minus, control: true): () {
              unawaited(controller.adjustFontSize(-1));
            },
            const SingleActivator(
              LogicalKeyboardKey.numpadSubtract,
              control: true,
            ): () {
              unawaited(controller.adjustFontSize(-1));
            },
            const SingleActivator(LogicalKeyboardKey.escape): () {
              if (controller.isFindPanelVisible) {
                controller.setFindPanelVisible(false);
              }
            },
          },
          child: PopScope(
            canPop: canPopDirectly,
            onPopInvokedWithResult: (didPop, _) async {
              if (didPop) return;
              if (controller.isFindPanelVisible) {
                controller.setFindPanelVisible(false);
                return;
              }
              final shouldExit = await _confirmLeaveDirtyDocument();
              if (shouldExit && mounted) {
                await SystemNavigator.pop();
              }
            },
            child: Scaffold(
              key: _scaffoldKey,
              resizeToAvoidBottomInset: true,
              appBar: isDesktop
                  ? null
                  : EditorAppBar(
                      controller: controller,
                      onOpenDrawer: () {
                        _editorFocusNode.unfocus();
                        _scaffoldKey.currentState?.openDrawer();
                      },
                      onSave: () => controller.saveDocument(),
                      onRenameTitle: _handleRenameTitle,
                      onMenuAction: _handleMenuAction,
                    ),
              drawer: isDesktop
                  ? null
                  : EditorDrawer(
                      controller: controller,
                      onNewFile: _handleNewFile,
                      onOpenFile: _handleOpenFile,
                      onOpenRecent: _handleOpenRecent,
                      onOpenFormat: _openFormatSheet,
                      onConvertToSimplified: () =>
                          controller.convertTraditionalToSimplified(),
                      onOpenSettings: _openSettingsSheet,
                    ),
              body: SafeArea(
                top: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isDesktop) ...[
                      DesktopTitleBar(
                        controller: controller,
                        sidebarVisible: _sidebarVisible,
                        onToggleSidebar: () {
                          setState(() => _sidebarVisible = !_sidebarVisible);
                        },
                        onRenameTitle: _handleRenameTitle,
                        onMenuAction: _handleMenuAction,
                        onRequestClose: _handleRequestCloseWindow,
                      ),
                      DesktopToolbar(
                        controller: controller,
                        onNewFile: _handleNewFile,
                        onOpenFile: _handleOpenFile,
                        onSave: () => controller.saveDocument(),
                        onSaveAs: () => controller.saveDocumentAs(),
                        onOpenFormat: _openFormatSheet,
                        onConvertToSimplified: () =>
                            controller.convertTraditionalToSimplified(),
                        onOpenEncoding: _openEncodingSheet,
                        onOpenSettings: _openSettingsSheet,
                      ),
                    ],
                    Expanded(
                      child: showDesktopSidebar
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                WorkspaceSidebar(
                                  controller: controller,
                                  onOpenRecent: _handleOpenRecent,
                                  onOpenStats: () =>
                                      showStatisticsDialog(context, controller),
                                  onOpenSettings: _openSettingsSheet,
                                ),
                                Expanded(child: editorColumn),
                              ],
                            )
                          : editorColumn,
                    ),
                    EditorStatusBar(
                      controller: controller,
                      onTapGoToLine: _handleGoToLine,
                      onTapStats: () => showStatisticsDialog(context, controller),
                      onTapEncoding: _openEncodingSheet,
                    ),
                    if (!isDesktop)
                      QuickAccessoryBar(
                        controller: controller,
                        editorFocusNode: _editorFocusNode,
                        onOpenFormat: _openFormatSheet,
                        onConvertToSimplified: () =>
                            controller.convertTraditionalToSimplified(),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DraftRecoveryBanner extends StatelessWidget {
  const _DraftRecoveryBanner({
    required this.title,
    required this.onRestore,
    required this.onDiscard,
  });

  final String title;
  final VoidCallback onRestore;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final palette = context.editorPalette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: palette.accentSoft,
        border: Border(
          bottom: BorderSide(color: palette.chromeBorder),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.restore_rounded,
            size: 16,
            color: palette.accent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '发现「$title」的未保存草稿',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: palette.textPrimary,
              ),
            ),
          ),
          AppGhostButton(
            label: '丢弃',
            compact: true,
            onPressed: onDiscard,
          ),
          const SizedBox(width: 4),
          AppHoverButton(
            label: '恢复',
            isAccent: true,
            compact: true,
            onTap: onRestore,
          ),
        ],
      ),
    );
  }
}
