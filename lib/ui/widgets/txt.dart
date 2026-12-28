import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';

export '../../core/i18n.dart' show gemWords, tr, trn;

/// A [Text] in the player's language. The game uses it for every text, so
/// a plain `Txt('Settings')`, const or not, is translated where it shows.
class Txt extends Text {
  const Txt(
    super.data, {
    super.key,
    super.style,
    super.strutStyle,
    super.textAlign,
    super.textDirection,
    super.softWrap,
    super.overflow,
    super.textScaler,
    super.maxLines,
    super.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final said = tr(data!);
    final label = trn(semanticsLabel);
    if (said == data && label == semanticsLabel) return super.build(context);
    return Text(
      said,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: label,
    );
  }
}
