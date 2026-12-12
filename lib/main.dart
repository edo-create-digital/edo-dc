import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/store.dart';
import 'state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  // The home screen shows at once; history and last setups arrive a moment later.
  final state = AppState(FileAppStore())..load();
  runApp(EdoDcApp(state: state));
}

/// The OFL requires the licence to travel with the fonts: show it on the licence page.
void _registerFontLicenses() {
  for (final (pkg, file) in const [
    ('Poppins', 'assets/licenses/Poppins-OFL.txt'),
    ('Inter', 'assets/licenses/Inter-OFL.txt'),
  ]) {
    LicenseRegistry.addLicense(() async* {
      yield LicenseEntryWithLineBreaks([pkg], await rootBundle.loadString(file));
    });
  }
}
