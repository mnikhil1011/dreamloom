import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../services/cloud_save.dart';
import '../../ui/widgets/txt.dart';

/// Settings row for Google Play Games cloud save: sign in, or save now.
/// Hidden in builds without Play Games.
class CloudSaveTile extends ConsumerStatefulWidget {
  const CloudSaveTile({super.key});

  @override
  ConsumerState<CloudSaveTile> createState() => _CloudSaveTileState();
}

class _CloudSaveTileState extends ConsumerState<CloudSaveTile> {
  bool? _available;
  bool _signedIn = false;
  bool _busy = false;
  String? _note;
  bool _failed = false;

  CloudSave get _cloud => ref.read(servicesProvider).cloud;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    bool available;
    bool signedIn;
    try {
      available = await _cloud.available();
      signedIn = available && await _cloud.signIn();
    } catch (_) {
      // A Play Games error hides the row rather than crashing Settings.
      available = false;
      signedIn = false;
    }
    if (!mounted) return;
    setState(() {
      _available = available;
      _signedIn = signedIn;
    });
  }

  Future<void> _act() async {
    // A second tap while working would sign in or upload twice.
    if (_busy) return;
    setState(() => _busy = true);
    const unreachable =
        'Couldn’t reach the cloud. Check your internet, then try again.';
    var failed = true;
    var note = unreachable;
    try {
      final wasSignedIn = _signedIn;
      if (!wasSignedIn) _signedIn = await _cloud.signIn(interactive: true);
      if (!_signedIn) {
        note = 'Couldn’t sign in to Google Play Games.';
      } else {
        // Sign-in alone uploads nothing; make sure the cloud has the
        // latest of this town.
        final save = ref.read(servicesProvider).save;
        var ok = false;
        if (save is CloudBackedSaveService) {
          await ref.read(gameProvider.notifier).saveNow();
          ok = await save.flush();
        }
        failed = wasSignedIn && !ok;
        note = !wasSignedIn
            ? 'Signed in. Your town is backed up.'
            : (ok ? 'Saved to the cloud.' : unreachable);
      }
    } catch (_) {
      // A Play Games error: say so; the spinner must never stay for ever.
      note = unreachable;
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _note = note;
          _failed = failed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_available != true) return const SizedBox.shrink();
    return ListTile(
      key: const Key('cloud-save'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.cloud_rounded),
      title: Txt('Cloud save', style: baloo(15)),
      subtitle: Txt(
        _note ??
            (_signedIn
                ? 'Backed up to Google Play Games.'
                : 'Sign in to keep your town on a new phone.'),
        style: baloo(14, color: Palette.textDim),
      ),
      trailing: _busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : TextButton(
              key: const Key('cloud-save-action'),
              onPressed: _act,
              child: Txt(
                _failed ? 'Retry' : (_signedIn ? 'Save now' : 'Sign in'),
              ),
            ),
    );
  }
}
