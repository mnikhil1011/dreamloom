import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../services/cloud_save.dart';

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

  CloudSave get _cloud => ref.read(servicesProvider).cloud;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final available = await _cloud.available();
    final signedIn = available && await _cloud.signIn();
    if (!mounted) return;
    setState(() {
      _available = available;
      _signedIn = signedIn;
    });
  }

  Future<void> _act() async {
    setState(() => _busy = true);
    String note;
    if (!_signedIn) {
      _signedIn = await _cloud.signIn(interactive: true);
      note = _signedIn
          ? 'Signed in. Your town is backed up.'
          : "Couldn't sign in.";
    } else {
      final save = ref.read(servicesProvider).save;
      final ok = save is CloudBackedSaveService && await save.flush();
      note = ok
          ? 'Saved to the cloud.'
          : "Couldn't reach the cloud. Try later.";
    }
    if (_signedIn) {
      // Sign-in alone uploads nothing; make sure the cloud has this town.
      final save = ref.read(servicesProvider).save;
      if (save is CloudBackedSaveService) {
        await ref.read(gameProvider.notifier).saveNow();
        await save.flush();
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _note = note;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_available != true) return const SizedBox.shrink();
    return ListTile(
      key: const Key('cloud-save'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.cloud_rounded),
      title: Text('Cloud save', style: baloo(15)),
      subtitle: Text(
        _note ??
            (_signedIn
                ? 'Backed up to Google Play Games.'
                : 'Sign in to keep your town on a new phone.'),
        style: baloo(11, color: Palette.textDim),
      ),
      trailing: _busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : TextButton(
              key: const Key('cloud-save-action'),
              onPressed: _act,
              child: Text(_signedIn ? 'Save now' : 'Sign in'),
            ),
    );
  }
}
