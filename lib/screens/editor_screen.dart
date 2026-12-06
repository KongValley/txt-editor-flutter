import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/editor_controller.dart';
import '../models/recent_file.dart';
import '../theme/editor_theme.dart';
import '../widgets/dialogs.dart';
import '../widgets/editor_app_bar.dart';
import '../widgets/editor_canvas.dart';
import '../widgets/editor_drawer.dart';
import '../widgets/encoding_sheet.dart';
import '../widgets/find_replace_bar.dart';
import '../widgets/quick_accessory_bar.dart';
import '../widgets/settings_sheet.dart';
import '../widgets/status_bar.dart';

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

  @override
  void initState() {
    super.initState();
    _noticeSub = widget.controller.notifications.listen(_showNotice);
    widget.controller.addListener(_checkExternalIntentPrompt);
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
    _noticeSub?.cancel();
    widget.controller.removeListener(_checkExternalIntentPrompt);
    _editorFocusNode.dispose();
    super.dispose();
  }

  void _showNotice(EditorNotification notice) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(notice.message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        backgroundColor:
            notice.isError ? Theme.of(context).colorScheme.error : null,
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) =>
          EncodingAndLineEndingSheet(controller: widget.controller),
    );
  }

  void _openSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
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
      case EditorMenuAction.settings:
        _openSettingsSheet();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final canPopDirectly =
            !controller.isFindPanelVisible && !controller.document.isDirty;

        return PopScope(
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
            appBar: EditorAppBar(
              controller: controller,
              onOpenDrawer: () {
                _editorFocusNode.unfocus();
                _scaffoldKey.currentState?.openDrawer();
              },
              onSave: () => controller.saveDocument(),
              onRenameTitle: _handleRenameTitle,
              onMenuAction: _handleMenuAction,
            ),
            drawer: EditorDrawer(
              controller: controller,
              onNewFile: _handleNewFile,
              onOpenFile: _handleOpenFile,
              onOpenRecent: _handleOpenRecent,
              onOpenSettings: _openSettingsSheet,
            ),
            body: SafeArea(
              top: false,
              child: Column(
                children: [
                  if (controller.isLoading)
                    const LinearProgressIndicator(minHeight: 2),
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
                  EditorStatusBar(
                    controller: controller,
                    onTapGoToLine: _handleGoToLine,
                    onTapStats: () => showStatisticsDialog(context, controller),
                    onTapEncoding: _openEncodingSheet,
                  ),
                  QuickAccessoryBar(
                    controller: controller,
                    editorFocusNode: _editorFocusNode,
                  ),
                ],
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
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        border: Border(
          bottom: BorderSide(color: palette.chromeBorder),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.restore_rounded,
            size: 18,
            color: colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '发现「$title」的未保存草稿',
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: onDiscard,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('丢弃'),
          ),
          FilledButton.tonal(
            onPressed: onRestore,
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            child: const Text('恢复'),
          ),
        ],
      ),
    );
  }
}
