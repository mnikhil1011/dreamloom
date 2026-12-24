import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../widgets/txt.dart';

/// A link as a QR code: any phone's camera opens it.
class QrPicture extends StatelessWidget {
  QrPicture(String data, {super.key, this.size = 168})
    : image = QrImage(
        QrCode(
          payload: QrPayload.fromString(data),
          errorCorrectLevel: QrErrorCorrectLevel.medium,
        ),
      );

  final QrImage image;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: tr('QR code with your invite link'),
    child: Container(
      width: size,
      height: size,
      // Scanners need the quiet edge and a light ground.
      padding: EdgeInsets.all(size * 0.09),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: CustomPaint(painter: _QrPainter(image)),
    ),
  );
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.image);

  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    final n = image.moduleCount;
    final cell = size.width / n;
    final ink = Paint()
      ..color = const Color(0xFF1B1842)
      ..isAntiAlias = false;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (image.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell + 0.3, cell + 0.3),
            ink,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => !identical(old.image, image);
}
