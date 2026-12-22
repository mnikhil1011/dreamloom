import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/stations.dart';
import '../world/world_camera.dart';
import '../world/world_view.dart';
import 'station_cards.dart';
import 'town_map.dart';
import 'world_home.dart';

/// Shared by the world, its station panel, the HUD and Luma's guide: the
/// camera, which station card is open, and the keys the guide points at.
class HomeController extends ChangeNotifier {
  HomeController()
    : camera = WorldCamera(
        centre: TownMap.home,
        bounds: TownMap.bounds,
        home: TownMap.home,
      );

  final WorldCamera camera;
  final worldKey = GlobalKey<WorldViewState>();
  final worldHomeKey = GlobalKey<WorldHomeState>();

  /// Wraps the open card's x1 upgrade button and its Hire button.
  final upgradeKey = GlobalKey(debugLabel: 'guide-upgrade');
  final hireKey = GlobalKey(debugLabel: 'guide-hire');

  /// The bottom-bar destinations, by tab index.
  final navKeys = List.generate(5, (i) => GlobalKey(debugLabel: 'nav-$i'));

  /// Whether camera moves glide (off in widget tests that freeze time).
  bool animate = true;

  StationRef? _selected;
  int _generation = 0;

  /// Bumped at every card change: tells the open card from one still
  /// sliding away.
  int get cardGeneration => _generation;
  StationRef? get selected => _selected;

  /// Opens [r]'s card (or closes the panel with null).
  void select(StationRef? r) {
    if (r == _selected) return;
    _selected = r;
    _generation++;
    notifyListeners();
  }

  /// Glides the camera to [p] (at [zoom], if given).
  void flyTo(WorldPoint p, {double? zoom, Duration? duration}) {
    camera.flyTo(
      p,
      zoom: zoom,
      duration: animate
          ? (duration ?? const Duration(milliseconds: 900))
          : Duration.zero,
    );
  }

  /// Glides so [p] sits in the upper part of the screen, clear of the
  /// station panel.
  void showAbovePanel(WorldPoint p) {
    final vp = camera.viewport;
    final screen = camera.toScreen(p);
    if (screen.dy < vp.height * 0.42 && screen.dy > 80) return;
    // Move the camera so p lands at 32% of the height.
    final want = Offset(vp.width / 2, vp.height * 0.32);
    final delta = screen - want;
    final centre = camera.toWorld(Offset(vp.width / 2, vp.height / 2) + delta);
    flyTo(centre, duration: const Duration(milliseconds: 450));
  }

  /// The world point of a district, a station, or the camera centre.
  WorldPoint districtPoint(DistrictId d) => TownMap.centreOf(d);

  @override
  void dispose() {
    camera.dispose();
    super.dispose();
  }
}

/// A lesson the player asked Luma to repeat (from "Ask Luma"), waiting
/// for the town to show it.
class LumaReplay extends Notifier<String?> {
  @override
  String? build() => null;

  void ask(String lessonId) => state = lessonId;
  void clear() => state = null;
}

final lumaReplayProvider = NotifierProvider<LumaReplay, String?>(
  LumaReplay.new,
);
