import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../data/store.dart';
import '../domain/game_config.dart';
import '../domain/records.dart';

/// The saved data of the app and the changes the screens make to it.
class AppState extends ChangeNotifier {
  AppState(this._store);

  final AppStore _store;

  AppData data = const AppData();
  bool loaded = false;

  /// Reads the saved data. An unreadable file must not lock the app: start empty then.
  Future<void> load() async {
    try {
      data = await _store.load();
    } catch (e) {
      debugPrint('edo-dc: saved data unreadable, starting empty ($e)');
      data = const AppData();
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> addRecord(MatchRecord record) =>
      _update(data.copyWith(history: [record, ...data.history]));

  Future<void> deleteRecord(String id) =>
      _update(data.copyWith(history: [for (final r in data.history) if (r.id != id) r]));

  Future<void> clearHistory() => _update(data.copyWith(history: const []));

  Future<void> rememberConfig(GameConfig config) =>
      _update(data.copyWith(lastConfigs: {...data.lastConfigs, config.mode.name: config}));

  Future<void> _update(AppData next) async {
    data = next;
    notifyListeners();
    try {
      await _store.save(next);
    } catch (e) {
      debugPrint('edo-dc: could not save ($e)');
    }
  }
}

/// Makes the [AppState] available below; widgets that read it rebuild when it changes.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
