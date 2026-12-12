import 'package:edo_dc/app.dart';
import 'package:edo_dc/data/store.dart';
import 'package:edo_dc/domain/game_config.dart';
import 'package:edo_dc/state/app_state.dart';
import 'package:edo_dc/ui/screens/game_screen.dart';
import 'package:edo_dc/ui/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> setSize(WidgetTester t, Size size) async {
    await t.binding.setSurfaceSize(size);
    addTearDown(() => t.binding.setSurfaceSize(null));
  }

  Future<MemoryAppStore> pumpApp(WidgetTester t) async {
    final store = MemoryAppStore();
    final state = AppState(store);
    await state.load();
    await setSize(t, const Size(420, 1400));
    await t.pumpWidget(EdoDcApp(state: state));
    await t.pumpAndSettle();
    return store;
  }

  testWidgets('home shows the four games, the edo-dc logo and the edo - create digital logo', (t) async {
    await pumpApp(t);
    expect(find.text('edo-dc'), findsOneWidget);
    for (final key in ['mode-x01', 'mode-clock', 'mode-cricket', 'mode-killer']) {
      expect(find.byKey(Key(key)), findsOneWidget);
    }
    // Logo edo-dc im Kopf, Logo edo - create digital unten.
    expect(find.byType(Image), findsNWidgets(2));
  });

  testWidgets('X01: start a game, tap the bullseye, take the dart back', (t) async {
    final store = await pumpApp(t);
    await t.tap(find.byKey(const Key('mode-x01')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('start-game')));
    await t.pumpAndSettle();
    expect(store.data.lastConfigs.keys, ['x01']);
    expect(find.text('501'), findsOneWidget);

    // The middle of the board is the bullseye: 50 points.
    await t.tap(find.byKey(const Key('board')));
    await t.pump();
    expect(find.text('451'), findsOneWidget);
    expect(find.text('Bull'), findsOneWidget);

    await t.tap(find.byKey(const Key('undo')));
    await t.pump();
    expect(find.text('501'), findsOneWidget);
    expect(find.text('Bull'), findsNothing);
  });

  // Every game on a phone (upright) and on a wide screen: three darts must lay out
  // without errors and pass the turn on.
  for (final mode in GameMode.values) {
    for (final size in const [Size(420, 900), Size(1100, 700)]) {
      testWidgets('$mode lays out at ${size.width.round()} x ${size.height.round()}', (t) async {
        await setSize(t, size);
        final state = AppState(MemoryAppStore());
        await state.load();
        final config = GameConfig(
          mode: mode,
          players: const [PlayerSetup(name: 'Anna'), PlayerSetup(name: 'Ben')],
        );
        await t.pumpWidget(
          AppScope(
            state: state,
            child: MaterialApp(theme: edoTheme(), home: GameScreen(config: config)),
          ),
        );
        await t.pumpAndSettle();
        for (var i = 0; i < 3; i++) {
          await t.tap(find.byKey(const Key('board')));
          await t.pump();
        }
        expect(find.byKey(const Key('hint')), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  }
}
