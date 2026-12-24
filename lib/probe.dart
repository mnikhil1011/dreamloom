// Throwaway: three ways to tint a nightcap, side by side.
import 'package:material_ui/material_ui.dart';
import 'ui/islands/island_art.dart';
import 'ui/widgets/common.dart' show islandPics;

const tints = [Color(0xFFFF9FC8), Color(0xFF7FD6C2), Color(0xFFFFD45E), Color(0xFF9FB4FF)];

ColorFilter matrix(Color c) => ColorFilter.matrix([
  c.r, 0, 0, 0, 0, 0, c.g, 0, 0, 0, 0, 0, c.b, 0, 0, 0, 0, 0, 1, 0]);

class Cap extends StatelessWidget {
  const Cap(this.way, this.color, this.size, {super.key});
  final int way; final Color color; final double size;
  @override
  Widget build(BuildContext context) {
    final unit = size / 1.36;
    Widget layer(String name, [Color? tint]) {
      final (w, h, x, y) = islandPics[name]!;
      final px = (h * unit * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(1, 400);
      Widget pic(Color? c) => Image.asset(IslandPic.asset(name), fit: BoxFit.fill, cacheHeight: px,
        filterQuality: FilterQuality.medium, color: c, colorBlendMode: BlendMode.modulate);
      return Positioned(
        left: size / 2 - x * unit, top: size * 0.985 - y * unit, width: w * unit, height: h * unit,
        child: tint == null ? pic(null) : switch (way) {
          0 => pic(tint),
          1 => ColorFiltered(colorFilter: matrix(tint), child: pic(null)),
          _ => DecoratedBox(decoration: BoxDecoration(image: DecorationImage(
              image: ResizeImage(AssetImage(IslandPic.asset(name)), height: px),
              fit: BoxFit.fill, filterQuality: FilterQuality.medium, colorFilter: matrix(tint)))),
        });
    }
    return SizedBox.square(dimension: size, child: Stack(clipBehavior: Clip.none, children: [
      layer('menu_face'), layer('menu_brim'), layer('menu_cap', color)]));
  }
}

void main() => runApp(MaterialApp(debugShowCheckedModeBanner: false, home: Scaffold(
  backgroundColor: const Color(0xFF1E1B4B),
  body: SafeArea(child: Column(children: [
    for (final way in [0, 1, 2]) ...[
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        for (final t in tints) Cap(way, t, 70)]),
      const SizedBox(height: 14),
    ],
  ])))));
