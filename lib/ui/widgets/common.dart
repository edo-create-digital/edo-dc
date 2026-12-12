import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

/// Card with the edo look (white, warm border, 20 px radius).
class EdoCard extends StatelessWidget {
  const EdoCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: padding, child: child),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// A tile to tap: icon, title and one line of explanation.
class EdoTile extends StatelessWidget {
  const EdoTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent = EdoColors.orangeText,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: EdoSizes.minTouch,
                height: EdoSizes.minTouch,
                decoration: BoxDecoration(
                  color: EdoColors.peach,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accent),
              ),
              const SizedBox(height: 12),
              Text(title, style: text.titleMedium),
              const SizedBox(height: 4),
              Text(subtitle, style: text.bodySmall?.copyWith(color: EdoColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lays tiles out in rows of equal height: two per row on phones, more on wide screens.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.children, this.minTileWidth = 160});

  final List<Widget> children;
  final double minTileWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final int cols = (c.maxWidth / minTileWidth).floor().clamp(2, 4).toInt();
      final rows = <Widget>[];
      for (var start = 0; start < children.length; start += cols) {
        final cells = <Widget>[];
        for (var i = start; i < start + cols; i++) {
          if (i > start) cells.add(const SizedBox(width: EdoSizes.gap));
          // Empty cells keep the tiles of a short last row at the same width.
          cells.add(Expanded(child: i < children.length ? children[i] : const SizedBox()));
        }
        if (start > 0) rows.add(const SizedBox(height: EdoSizes.gap));
        rows.add(
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells),
          ),
        );
      }
      return Column(children: rows);
    },
  );
}

/// Round badge with the first letter of a name, or a robot for a bot.
class PlayerBadge extends StatelessWidget {
  const PlayerBadge({super.key, required this.name, this.isBot = false, this.size = 28});

  final String name;
  final bool isBot;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(color: EdoColors.peach, shape: BoxShape.circle),
    child: isBot
        ? Icon(Icons.smart_toy, size: size * 0.6, color: EdoColors.orangeText)
        : Text(
            name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: size * 0.5,
              color: EdoColors.orangeText,
            ),
          ),
  );
}

/// The page frame of the list screens: centred and not wider than [EdoSizes.pageMax].
class PageList extends StatelessWidget {
  const PageList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: EdoSizes.pageMax),
      child: ListView(padding: const EdgeInsets.all(EdoSizes.pagePad), children: children),
    ),
  );
}
