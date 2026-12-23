import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../ui/widgets/txt.dart';

/// What shows while the game or the town's pictures load: the night sky,
/// a progress bar, and Retry if it failed (1.5).
class TownBackdrop extends StatelessWidget {
  const TownBackdrop({
    super.key,
    required this.message,
    this.title = false,
    this.onRetry,
  });

  final String message;
  final bool title;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E0C2A), Color(0xFF1B1846), Color(0xFF2B5079)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title)
              Txt(
                'Dreamloom',
                style: baloo(36, weight: 800, color: Palette.moonGold),
              ),
            const SizedBox(height: 12),
            Txt(
              message,
              textAlign: TextAlign.center,
              style: baloo(15, color: Palette.text),
            ),
            const SizedBox(height: 16),
            if (onRetry != null)
              FilledButton(
                key: const Key('town-retry'),
                onPressed: onRetry,
                child: const Txt('Retry'),
              )
            else
              SizedBox(
                width: 160,
                child: LinearProgressIndicator(
                  // A still bar where animations are off.
                  value: still ? 0.5 : null,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  color: Palette.moonGold,
                  backgroundColor: const Color(0x33F4F1FF),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
