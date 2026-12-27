import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../widgets/bounce.dart';
import '../widgets/txt.dart';
import 'station_cards.dart';

/// "Go" (1.9): the town flies to [station] and opens its card with the
/// upgrade in reach; from an island it sails home first. One way for
/// requests and every list. The mission card is on the town itself and
/// calls [WorldHomeState.goTo] at once.
void goToStation(WidgetRef ref, StationRef station) =>
    ref.read(mapRequestProvider.notifier).go(station);

/// How every Go looks: a gold pill with an arrow.
class GoPill extends StatelessWidget {
  const GoPill({super.key});

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 34),
    padding: const EdgeInsets.fromLTRB(12, 3, 6, 3),
    decoration: BoxDecoration(
      color: Palette.moonGold,
      borderRadius: BorderRadius.circular(17),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Txt(
          'Go',
          style: baloo(
            16,
            weight: 800,
            height: 1.1,
            color: const Color(0xFF3A2A12),
          ),
        ),
        const Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: Color(0xFF3A2A12),
        ),
      ],
    ),
  );
}

/// A Go pill that is its own button (48 dp high under the finger).
class GoButton extends ConsumerWidget {
  const GoButton({super.key, required this.station});

  final StationRef station;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Semantics(
    button: true,
    label: tr('Go'),
    excludeSemantics: true,
    child: Bounce(
      onTap: () => goToStation(ref, station),
      child: const SizedBox(
        height: 48,
        child: Center(widthFactor: 1, child: GoPill()),
      ),
    ),
  );
}
