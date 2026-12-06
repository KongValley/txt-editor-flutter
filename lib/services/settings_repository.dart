import 'package:shared_preferences/shared_preferences.dart';
import '../models/editor_settings.dart';
import '../models/recent_file.dart';

abstract class SettingsStore {
  Future<EditorSettings> loadSettings();
  Future<void> saveSettings(EditorSettings settings);
  Future<List<RecentFile>> loadRecentFiles();
  Future<void> saveRecentFiles(List<RecentFile> files);
}

class SharedPrefsSettingsStore implements SettingsStore {
  static const _settingsKey = 'txt_editor_settings_v1';
  static const _recentFilesKey = 'txt_editor_recent_files_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<EditorSettings> loadSettings() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) {
      return const EditorSettings();
    }
    try {
      return EditorSettings.decode(raw);
    } catch (_) {
      return const EditorSettings();
    }
  }

  @override
  Future<void> saveSettings(EditorSettings settings) async {
    final prefs = await _getPrefs();
    await prefs.setString(_settingsKey, settings.encode());
  }

  @override
  Future<List<RecentFile>> loadRecentFiles() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_recentFilesKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      return RecentFile.decodeList(raw);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveRecentFiles(List<RecentFile> files) async {
    final prefs = await _getPrefs();
    await prefs.setString(_recentFilesKey, RecentFile.encodeList(files));
  }
}
