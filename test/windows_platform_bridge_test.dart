import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:txt_editor/services/platform_bridge.dart';
import 'package:txt_editor/services/windows_platform_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WindowsPlatformBridge', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('txt_editor_win_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('reads initial CLI file argument and saves updates cleanly', () async {
      final file = File('${tempDir.path}${Platform.pathSeparator}demo.txt');
      await file.writeAsString('初始小说内容');

      final bridge = WindowsPlatformBridge(
        initialArgs: ['--flag', file.path],
        appStorageDirOverride: tempDir,
      );

      final intent = await bridge.getInitialIntent();
      expect(intent, isNotNull);
      expect(intent!.kind, IncomingIntentKind.file);
      expect(intent.file?.name, 'demo.txt');
      expect(utf8.decode(intent.file!.bytes), '初始小说内容');

      // Second call consumes initial args only once
      expect(await bridge.getInitialIntent(), isNull);

      // Save updated bytes to disk
      final updated = Uint8List.fromList(utf8.encode('更新后的文本'));
      final saved = await bridge.saveDocument(file.path, updated);
      expect(saved.size, updated.length);
      expect(await file.readAsString(), '更新后的文本');
    });

    test('writes, reads, and deletes app autosave files', () async {
      final bridge = WindowsPlatformBridge(appStorageDirOverride: tempDir);

      await bridge.writeAppFile('autosave_content.txt', '草稿正文');
      expect(await bridge.readAppFile('autosave_content.txt'), '草稿正文');

      await bridge.deleteAppFile('autosave_content.txt');
      expect(await bridge.readAppFile('autosave_content.txt'), isNull);
    });

    test('throws NOT_FOUND when reading missing file', () async {
      final bridge = WindowsPlatformBridge(appStorageDirOverride: tempDir);

      expect(
        () => bridge.readDocument('${tempDir.path}${Platform.pathSeparator}missing.txt'),
        throwsA(
          isA<PlatformBridgeException>()
              .having((e) => e.code, 'code', 'NOT_FOUND'),
        ),
      );
    });

    test('throws FILE_TOO_LARGE when file exceeds maxFileBytes', () async {
      final largeFile =
          File('${tempDir.path}${Platform.pathSeparator}large.txt');
      await largeFile.writeAsBytes(Uint8List(64));

      final bridge = WindowsPlatformBridge(
        appStorageDirOverride: tempDir,
        maxFileBytes: 32,
      );

      expect(
        () => bridge.readDocument(largeFile.path),
        throwsA(
          isA<PlatformBridgeException>()
              .having((e) => e.code, 'code', 'FILE_TOO_LARGE'),
        ),
      );
    });

    test('saveDocument performs atomic write and leaves no temp files', () async {
      final target = File('${tempDir.path}${Platform.pathSeparator}atomic.txt');
      await target.writeAsString('old content');

      final bridge = WindowsPlatformBridge(appStorageDirOverride: tempDir);
      final updatedBytes = Uint8List.fromList(utf8.encode('atomic updated'));
      final result = await bridge.saveDocument(target.path, updatedBytes);

      expect(result.size, updatedBytes.length);
      expect(await target.readAsString(), 'atomic updated');

      final leftoverTemps = tempDir
          .listSync()
          .where((entry) => entry.path.endsWith('.tmp'))
          .toList();
      expect(leftoverTemps, isEmpty);
    });

    test('reads Windows read-only attribute as isWritable false', () async {
      final roFile =
          File('${tempDir.path}${Platform.pathSeparator}readonly.txt');
      await roFile.writeAsString('只读测试');
      await Process.run('attrib', ['+R', roFile.path]);
      try {
        final bridge = WindowsPlatformBridge(appStorageDirOverride: tempDir);
        final payload = await bridge.readDocument(roFile.path);
        expect(payload.isWritable, isFalse);
      } finally {
        await Process.run('attrib', ['-R', roFile.path]);
      }
    });

    test('invokes decodeBytes, encodeText, and revealFile over MethodChannel cleanly', () async {
      const channel = MethodChannel('com.txteditor.txt_editor/platform');
      final recordedCalls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        recordedCalls.add(call);
        switch (call.method) {
          case 'decodeBytes':
            return '解码结果';
          case 'encodeText':
            return Uint8List.fromList([0xB1, 0xE0]);
          case 'revealInExplorer':
            final args = call.arguments as Map<Object?, Object?>;
            return args['path'] == 'C:\\docs\\ok.txt';
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final bridge = WindowsPlatformBridge(appStorageDirOverride: tempDir);
      final decoded = await bridge.decodeBytes(
        Uint8List.fromList([1, 2]),
        'GB18030',
        reportErrors: true,
      );
      expect(decoded, '解码结果');

      final encoded = await bridge.encodeText('编', 'GB18030');
      expect(encoded, Uint8List.fromList([0xB1, 0xE0]));

      expect(await bridge.revealFile('C:\\docs\\ok.txt'), isTrue);
      expect(await bridge.revealFile('C:\\docs\\missing.txt'), isFalse);
      expect(
        recordedCalls.map((c) => c.method).toList(),
        ['decodeBytes', 'encodeText', 'revealInExplorer', 'revealInExplorer'],
      );
    });
  });
}
