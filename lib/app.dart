import 'package:material_ui/material_ui.dart';

import 'state/app_state.dart';
import 'ui/screens/home_screen.dart';
import 'ui/theme/tokens.dart';

class EdoDcApp extends StatelessWidget {
  const EdoDcApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: MaterialApp(
      title: 'edo-dc',
      theme: edoTheme(),
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    ),
  );
}
