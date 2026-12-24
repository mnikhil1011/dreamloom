import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'txt.dart';

/// One line where prices would be, while Google Play sends none.
class PricesNote extends StatelessWidget {
  const PricesNote({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('prices-note'),
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.cloud_off_rounded, size: 18, color: Palette.textDim),
        const SizedBox(width: 6),
        Flexible(
          child: Txt(
            'Prices can’t be loaded right now.',
            style: baloo(15, weight: 700),
          ),
        ),
      ],
    ),
  );
}
