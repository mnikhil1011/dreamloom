import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/links.dart';
import '../../app/theme.dart';
import '../../config/surveys.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/fly.dart';
import '../widgets/txt.dart';

/// Luma's five questions, one at a time; each answer is one tap.
class SurveySheet extends ConsumerStatefulWidget {
  const SurveySheet({super.key, required this.day});

  final int day;

  static Future<void> open(BuildContext context, int day) =>
      showGameSheet<void>(context, (_) => SurveySheet(day: day));

  @override
  ConsumerState<SurveySheet> createState() => _SurveySheetState();
}

class _SurveySheetState extends ConsumerState<SurveySheet> {
  final _answers = <String, int>{};

  @override
  Widget build(BuildContext context) {
    final all = Surveys.questions[widget.day]!;
    final at = _answers.length;
    final c = ref.read(gameProvider.notifier);
    if (at >= all.length) {
      return Column(
        key: const Key('survey-done'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetTitle(
            'Thank you!',
            picture: IslandPic('menu_letter', height: 64),
          ),
          Txt(
            'Every answer helps the town grow. Have an idea or found a bug?',
            textAlign: TextAlign.center,
            style: baloo(15, height: 1.25),
          ),
          TextButton(
            key: const Key('survey-more'),
            onPressed: () => Links.open(Links.support),
            child: Txt('Write to us', style: baloo(15, weight: 700)),
          ),
          ClaimButton(
            key: const Key('survey-claim'),
            stars: Surveys.stars,
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: Txt(tr('+{0} stars!', [Surveys.stars])),
          ),
          const SizedBox(height: 8),
        ],
      );
    }
    final q = all[at];
    return Column(
      key: const Key('survey-sheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetTitle(
          'Five quick taps',
          picture: const IslandPic('menu_letter', height: 64),
          purse: Txt(
            tr('{0} of {1}', [at + 1, all.length]),
            style: baloo(14, color: Palette.textDim),
          ),
        ),
        const SizedBox(height: 6),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Txt(
                  q.text,
                  textAlign: TextAlign.center,
                  style: baloo(19, weight: 800, height: 1.2),
                ),
                const SizedBox(height: 10),
                for (final (i, a) in q.answers.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton(
                      key: Key('survey-$at-$i'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: () {
                        setState(() => _answers[q.id] = i);
                        // Sent with the last tap: closing the thanks loses
                        // nothing.
                        if (at + 1 == all.length) {
                          c.answerSurvey(widget.day, _answers);
                        }
                      },
                      child: Txt(
                        a,
                        textAlign: TextAlign.center,
                        style: baloo(16, weight: 700),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        TextButton(
          key: const Key('survey-no'),
          onPressed: () {
            c.answerSurvey(widget.day, const {});
            Navigator.of(context).pop();
          },
          child: Txt('No, thanks', style: baloo(15, color: Palette.textDim)),
        ),
      ],
    );
  }
}
