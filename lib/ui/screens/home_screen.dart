import 'package:material_ui/material_ui.dart';

import '../../domain/game_config.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'history_screen.dart';
import 'setup_screen.dart';
import 'stats_screen.dart';

/// Version shown in the app; keep in step with pubspec.yaml.
const appVersion = '0.1.0';

/// Start: pick a game, or look at statistics and history.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    return Scaffold(
      body: SafeArea(
        child: PageList(
          children: [
            const _Header(),
            const SectionTitle('Spielen'),
            TileGrid(
              children: [
                EdoTile(
                  key: const Key('mode-x01'),
                  icon: Icons.adjust,
                  title: 'X01',
                  subtitle: '301, 501 oder 701 – runter auf null',
                  onTap: () => open(const SetupScreen(mode: GameMode.x01)),
                ),
                EdoTile(
                  key: const Key('mode-clock'),
                  icon: Icons.schedule,
                  title: 'Around the Clock',
                  subtitle: 'Von der 1 bis zur 20, dann das Bull',
                  onTap: () => open(const SetupScreen(mode: GameMode.clock)),
                ),
                EdoTile(
                  key: const Key('mode-cricket'),
                  icon: Icons.grid_on,
                  title: 'Cricket',
                  subtitle: '15 bis 20 und Bull zumachen',
                  onTap: () => open(const SetupScreen(mode: GameMode.cricket)),
                ),
                EdoTile(
                  key: const Key('mode-killer'),
                  icon: Icons.whatshot,
                  title: 'Killer',
                  subtitle: 'Eigene Zahl holen, den anderen die Leben nehmen',
                  onTap: () => open(const SetupScreen(mode: GameMode.killer)),
                ),
              ],
            ),
            const SectionTitle('Auswertung'),
            TileGrid(
              children: [
                EdoTile(
                  key: const Key('open-stats'),
                  icon: Icons.bar_chart,
                  title: 'Statistik',
                  subtitle: 'Schnitt, 180er, höchstes Finish',
                  accent: EdoColors.greenText,
                  onTap: () => open(const StatsScreen()),
                ),
                EdoTile(
                  key: const Key('open-history'),
                  icon: Icons.history,
                  title: 'Verlauf',
                  subtitle: 'Alle gespielten Spiele',
                  accent: EdoColors.greenText,
                  onTap: () => open(const HistoryScreen()),
                ),
              ],
            ),
            const SizedBox(height: EdoSizes.gap * 2),
            const BrandCard(),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: EdoColors.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.all(Radius.circular(EdoSizes.radiusCard)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('edo-dc', style: text.headlineSmall?.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                  'Tippen, wo der Dart steckt. Gerechnet wird von selbst.',
                  style: text.bodyMedium?.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset(
            'assets/branding/edo-dc.png',
            width: 84,
            height: 84,
            semanticLabel: 'Logo edo-dc',
          ),
        ],
      ),
    );
  }
}

/// Who made the app: the edo - create digital logo, and the way to the licences.
class BrandCard extends StatelessWidget {
  const BrandCard({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return EdoCard(
      child: Column(
        children: [
          Image.asset(
            'assets/branding/edo-create-digital.png',
            height: 64,
            fit: BoxFit.contain,
            semanticLabel: 'edo - create digital',
          ),
          const SizedBox(height: 8),
          Text(
            'Eine App von edo - create digital · Version $appVersion',
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: EdoColors.textMuted),
          ),
          TextButton(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'edo-dc',
              applicationVersion: appVersion,
            ),
            child: const Text('Lizenzen'),
          ),
        ],
      ),
    );
  }
}
