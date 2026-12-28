import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/stations.dart';
import '../world/world_camera.dart';
import '../world/world_view.dart';
import 'station_cards.dart';
import 'town_map.dart';
import 'world_home.dart';

/// How much of a station card shows (1.4): all of it, a strip with the
/// name and one Upgrade button, or nothing.
enum PanelSize { full, peek, closed }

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

  /// The buy side of each building's price tag (2.0), for Luma's finger.
  final chipKeys = <String, GlobalKey>{};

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

  String? _focus;

  /// The building tapped last: its chip stays out (2.0).
  String? get focus => _focus;

  void focusOn(String? id) {
    if (_focus == id) return;
    _focus = id;
    notifyListeners();
  }

  PanelSize _size = PanelSize.full;

  /// The size a card opens at: the last open size this session (full or
  /// peek).
  PanelSize _open = PanelSize.full;

  /// How much of the card shows ([PanelSize.closed] when none is open).
  PanelSize get panelSize => _selected == null ? PanelSize.closed : _size;

  /// The size the next card opens at.
  PanelSize get openSize => _open;

  /// Opens [r]'s card (or closes the panel with null), at the size last
  /// used.
  void select(StationRef? r) {
    if (r == _selected) return;
    _selected = r;
    if (r != null) _size = _open;
    _generation++;
    notifyListeners();
  }

  /// Grows or shrinks the open card; [PanelSize.closed] closes it. Full
  /// and peek are remembered for the next card.
  void setPanelSize(PanelSize size) {
    if (size == PanelSize.closed) {
      select(null);
      return;
    }
    _open = size;
    if (_size == size) return;
    _size = size;
    notifyListeners();
  }

  /// One step smaller (a swipe down): full to peek, peek to closed.
  void shrinkPanel() => setPanelSize(
    panelSize == PanelSize.full ? PanelSize.peek : PanelSize.closed,
  );

  /// One step bigger (a swipe up, the chevron).
  void growPanel() => setPanelSize(PanelSize.full);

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
    // A peek strip leaves most of the map: move only when it would cover
    // the station (or the HUD does).
    final peek = _open == PanelSize.peek;
    final low = peek ? 0.72 : 0.42;
    final top = peek ? 200.0 : 80.0;
    if (screen.dy < vp.height * low && screen.dy > top) return;
    // Move the camera so p lands at 32% of the height (50% under a peek).
    final want = Offset(vp.width / 2, vp.height * (peek ? 0.5 : 0.32));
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
