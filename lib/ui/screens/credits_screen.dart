import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../widgets/common.dart';
import '../../ui/widgets/txt.dart';

/// Shows CREDITS.md (bundled as an asset), as the spec requires.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Txt('Credits', style: baloo(20, weight: 700)),
      backgroundColor: Palette.skyTop,
    ),
    body: FutureBuilder<String>(
      future: DefaultAssetBundle.of(context).loadString('CREDITS.md'),
      builder: (context, snap) => SingleChildScrollView(
        padding: const EdgeInsets.all(16) + MediaQuery.paddingOf(context),
        child: ReadableWidth(
          child: Txt(
            (snap.data ?? '').replaceAll('#', '').trim(),
            key: const Key('credits-text'),
            style: baloo(14),
          ),
        ),
      ),
    ),
  );
}
