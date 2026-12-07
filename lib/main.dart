import 'package:flutter/material.dart';
import 'app.dart';

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(TxtEditorApp(initialArgs: args));
}
