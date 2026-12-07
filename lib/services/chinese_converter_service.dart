import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/services.dart';
import 'package:flutter_opencc_plus/flutter_opencc_plus.dart';

enum TraditionalToSimplifiedVariant {
  standard('通用繁转简', '保留原有用词，仅转换繁体字形与通用词汇（推荐小说使用）', OpenCCConfig.t2s),
  taiwanWithPhrases('台湾繁体转大陆简体', '同时转换常见台湾用语（如 軟體→软件、滑鼠→鼠标）', OpenCCConfig.tw2sp),
  hongKong('香港繁体转简体', '转换香港繁体字形与常见用词', OpenCCConfig.hk2s);

  const TraditionalToSimplifiedVariant(
    this.label,
    this.description,
    this.openccConfig,
  );

  final String label;
  final String description;
  final OpenCCConfig openccConfig;

  static TraditionalToSimplifiedVariant fromKey(String? key) {
    return TraditionalToSimplifiedVariant.values.firstWhere(
      (value) => value.name == key,
      orElse: () => TraditionalToSimplifiedVariant.standard,
    );
  }
}

abstract class ChineseConverterService {
  Future<String> convertToSimplified(
    String text, {
    TraditionalToSimplifiedVariant variant =
        TraditionalToSimplifiedVariant.standard,
  });

  void dispose() {}
}

class OpenCCChineseConverterService implements ChineseConverterService {
  OpenCCChineseConverterService({this.dataDirOverride});

  static const int _isolateThresholdChars = 4000;

  final String? dataDirOverride;
  String? _cachedDataDir;
  final Map<OpenCCConfig, ZhConverter> _cachedConverters = {};
  bool _disposed = false;

  Future<String> _getDataDir() async {
    if (_cachedDataDir != null) return _cachedDataDir!;
    if (dataDirOverride != null) {
      return _cachedDataDir = dataDirOverride!;
    }
    try {
      return _cachedDataDir = await resolveOpenCCDataDir();
    } on MissingPluginException {
      final fallback = _resolvePackageAssetsFallback();
      if (fallback != null) {
        return _cachedDataDir = fallback;
      }
      rethrow;
    }
  }

  static String? _resolvePackageAssetsFallback() {
    final configFile = File(
      '${Directory.current.path}${Platform.pathSeparator}.dart_tool${Platform.pathSeparator}package_config.json',
    );
    if (!configFile.existsSync()) return null;
    try {
      final decoded = jsonDecode(configFile.readAsStringSync());
      if (decoded is! Map<String, dynamic>) return null;
      final packages = decoded['packages'];
      if (packages is! List) return null;
      for (final entry in packages) {
        if (entry is Map<String, dynamic> &&
            entry['name'] == 'flutter_opencc_plus' &&
            entry['rootUri'] is String) {
          final rootUri = configFile.uri.resolve(entry['rootUri'] as String);
          if (rootUri.isScheme('file')) {
            final rootDir = Directory.fromUri(rootUri).path;
            final dir = Directory(
              '$rootDir${Platform.pathSeparator}assets${Platform.pathSeparator}opencc',
            );
            if (dir.existsSync()) {
              return dir.path;
            }
          }
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Future<String> convertToSimplified(
    String text, {
    TraditionalToSimplifiedVariant variant =
        TraditionalToSimplifiedVariant.standard,
  }) async {
    if (text.isEmpty) return text;
    final dataDir = await _getDataDir();
    final config = variant.openccConfig;

    if (text.length >= _isolateThresholdChars) {
      return Isolate.run(() {
        final converter = ZhConverter(config, dataDir: dataDir);
        try {
          return converter.convert(text);
        } finally {
          converter.dispose();
        }
      });
    }

    if (_disposed) {
      final converter = ZhConverter(config, dataDir: dataDir);
      try {
        return converter.convert(text);
      } finally {
        converter.dispose();
      }
    }

    final converter = _cachedConverters.putIfAbsent(
      config,
      () => ZhConverter(config, dataDir: dataDir),
    );
    return converter.convert(text);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final converter in _cachedConverters.values) {
      converter.dispose();
    }
    _cachedConverters.clear();
  }
}
