import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../screens/editor_screen.dart';
import '../theme/editor_theme.dart';

class TxtEditorApp extends StatefulWidget {
  const TxtEditorApp({
    super.key,
    this.controller,
  });

  final EditorController? controller;

  @override
  State<TxtEditorApp> createState() => _TxtEditorAppState();
}

class _TxtEditorAppState extends State<TxtEditorApp> {
  late final EditorController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? EditorController();
    _controller.initialize();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final platformBrightness = MediaQuery.platformBrightnessOf(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final theme = EditorTheme.build(
          _controller.settings.themePreset,
          platformBrightness,
        );
        return MaterialApp(
          title: 'TXT 编辑器',
          debugShowCheckedModeBanner: false,
          theme: theme,
          home: EditorScreen(controller: _controller),
        );
      },
    );
  }
}
