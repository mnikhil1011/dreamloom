import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../config/week.dart';
import '../islands/island_art.dart';
import '../widgets/txt.dart';

/// What gold leaves on the Festival Lawn: its picture and its name.
class LawnPrizeRow extends StatelessWidget {
  const LawnPrizeRow(this.prize, {super.key, this.at = 0});

  final String prize;

  /// The goal that brings it, where that isn't plain to see.
  final int at;

  @override
  Widget build(BuildContext context) {
    final p = Week.prizes[prize]!;
    return Row(
      key: const Key('lawn-prize'),
      children: [
        IslandPic('${p.folder}/$prize', height: 58),
        const SizedBox(width: 8),
        Expanded(
          child: Txt(
            at > 0
                ? tr('Goal {0}: {1}, to keep in your town', [at, tr(p.name)])
                : tr('{0}, to keep in your town', [tr(p.name)]),
            style: baloo(14, weight: 700),
          ),
        ),
      ],
    );
  }
}
