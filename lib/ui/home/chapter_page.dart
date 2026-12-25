import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../config/goals.dart';
import '../../config/venues.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';

/// A page of the storybook (1.8): a chapter is done. One big picture, one
/// line, and what it opened in the town.
class ChapterPage extends StatelessWidget {
  const ChapterPage({super.key, required this.number});

  /// Counted from 0.
  final int number;

  static Future<void> open(BuildContext context, int number) =>
      showGameDialog<void>(context, (_) => ChapterPage(number: number));

  static const _ink = Color(0xFF3A2A12);

  @override
  Widget build(BuildContext context) {
    final c = Goals.chapters[number];
    final opens = c.venue == null ? null : Venues.byId[c.venue];
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: SingleChildScrollView(
        child: Container(
          key: const Key('chapter-page'),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFF6DC), Color(0xFFF3DFB0)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFC79A4B), width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < Goals.chapters.length; i++)
                    Icon(
                      i <= number
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 22,
                      color: const Color(0xFFC79A4B),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Txt(
                c.title,
                textAlign: TextAlign.center,
                style: baloo(24, weight: 800, height: 1.1, color: _ink),
              ),
              const SizedBox(height: 10),
              Container(
                height: 190,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF1B1842), Color(0xFF5B4BA6)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: IslandPic(c.picture, height: 165),
              ),
              const SizedBox(height: 10),
              Txt(
                c.line,
                textAlign: TextAlign.center,
                style: baloo(16, weight: 700, height: 1.2, color: _ink),
              ),
              if (opens != null) ...[
                const SizedBox(height: 8),
                Txt(
                  tr('New in town: {0}!', [tr(opens.name)]),
                  key: const Key('chapter-opens'),
                  textAlign: TextAlign.center,
                  style: baloo(17, weight: 800, color: const Color(0xFF8A4B00)),
                ),
              ],
              const SizedBox(height: 14),
              PopButton(
                key: const Key('chapter-turn'),
                minWidth: 200,
                onPressed: () => Navigator.of(context).maybePop(),
                child: Txt(
                  opens != null ? 'Show me!' : 'Turn the page',
                  style: baloo(17, weight: 800, color: Palette.skyTop),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
