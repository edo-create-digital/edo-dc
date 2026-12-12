import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/dart_hit.dart';
import '../domain/game_config.dart';
import '../domain/records.dart';

/// Everything the app keeps on the device: the history and the last setup per game.
/// Nothing leaves the device.
class AppData {
  const AppData({this.history = const [], this.lastConfigs = const {}});

  factory AppData.fromJson(Json j) => AppData(
    history: [for (final r in (j['history'] as List?) ?? const []) MatchRecord.fromJson(r as Json)],
    lastConfigs: {
      for (final e in ((j['last_configs'] as Map?) ?? const {}).entries)
        '${e.key}': GameConfig.fromJson(e.value as Json),
    },
  );

  /// Newest first.
  final List<MatchRecord> history;

  /// The last setup per game mode (key: name of the mode), so names and options come
  /// back the next time.
  final Map<String, GameConfig> lastConfigs;

  AppData copyWith({List<MatchRecord>? history, Map<String, GameConfig>? lastConfigs}) =>
      AppData(history: history ?? this.history, lastConfigs: lastConfigs ?? this.lastConfigs);

  Json toJson() => {
    'version': 1,
    'history': [for (final r in history) r.toJson()],
    'last_configs': {for (final e in lastConfigs.entries) e.key: e.value.toJson()},
  };
}

abstract class AppStore {
  Future<AppData> load();
  Future<void> save(AppData data);
}

/// Plain JSON file in the app's own folder.
class FileAppStore implements AppStore {
  Future<File> _file() async =>
      File('${(await getApplicationSupportDirectory()).path}/edo_dc_v1.json');

  @override
  Future<AppData> load() async {
    final f = await _file();
    if (!await f.exists()) return const AppData();
    return AppData.fromJson(jsonDecode(await f.readAsString()) as Json);
  }

  /// Write to a temp file, then rename: a crash never leaves half a history.
  @override
  Future<void> save(AppData data) async {
    final f = await _file();
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(data.toJson()), flush: true);
    await tmp.rename(f.path);
  }
}

/// Keeps the data in memory only (tests).
class MemoryAppStore implements AppStore {
  MemoryAppStore([this.data = const AppData()]);

  AppData data;

  @override
  Future<AppData> load() async => data;

  @override
  Future<void> save(AppData d) async => data = d;
}
