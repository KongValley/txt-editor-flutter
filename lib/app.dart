import 'package:flutter/material.dart';
import '../controllers/editor_controller.dart';
import '../screens/editor_screen.dart';
import '../theme/editor_theme.dart';
import '../widgets/design_system.dart';

class TxtEditorApp extends StatefulWidget {
  const TxtEditorApp({
    super.key,
    this.controller,
    this.initialArgs = const [],
  });

  final EditorController? controller;
  final List<String> initialArgs;

  @override
  State<TxtEditorApp> createState() => _TxtEditorAppState();
}

class _TxtEditorAppState extends State<TxtEditorApp>
    with WidgetsBindingObserver {
  late final EditorController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        EditorController(initialArgs: widget.initialArgs);
    _controller.initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      AppInteractionGuard.resetAll();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
