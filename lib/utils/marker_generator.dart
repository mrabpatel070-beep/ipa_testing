import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MarkerGenerator {
  static Future<BitmapDescriptor> createCustomMarkerBitmap(
    String name, {
    Color color = const Color(0xFF4CAF50),
  }) async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    final int size = 150; // Increased size for better resolution
    final double w = size.toDouble();
    final double h = size.toDouble();
    // deleted duplicate w and h

    // Gradient for 3D effect
    final Paint gradientPaint =
        Paint()
          ..shader = ui.Gradient.linear(Offset(0, 0), Offset(w, h), [
            color.withOpacity(0.8),
            color,
          ]);

    final Paint borderPaint =
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6;

    final Paint innerDotPaint = Paint()..color = Colors.white;

    final Paint shadowPaint =
        Paint()
          ..color = Colors.black.withOpacity(0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    // Path for Teardrop Pin
    final Path path = Path();
    path.moveTo(w / 2, h); // Bottom tip
    path.quadraticBezierTo(w * 0.1, h * 0.6, w * 0.1, h * 0.35); // Left curve
    path.arcToPoint(
      Offset(w * 0.9, h * 0.35),
      radius: Radius.circular(w * 0.4),
      clockwise: true,
    ); // Top circle arc
    path.quadraticBezierTo(w * 0.9, h * 0.6, w / 2, h); // Right curve
    path.close();

    // Draw Shadow
    canvas.save();
    canvas.translate(0, 5);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    // Draw Pin Body
    canvas.drawPath(path, gradientPaint);
    canvas.drawPath(path, borderPaint);

    // Draw Inner White Circle (for text background)
    canvas.drawCircle(Offset(w / 2, h * 0.35), w * 0.25, innerDotPaint);

    // Initials Logic
    String initials = '';
    List<String> names = name.split(' ');
    if (names.isNotEmpty) {
      initials += names[0][0].toUpperCase();
      if (names.length > 1) {
        initials += names[1][0].toUpperCase();
      }
    } else {
      initials = '?';
    }

    // Draw Initials
    TextPainter painter = TextPainter(textDirection: TextDirection.ltr);
    painter.text = TextSpan(
      text: initials,
      style: TextStyle(
        fontSize: size * 0.22, // Adjusted font size
        color: color, // Text color matches pin color
        fontWeight: FontWeight.w900,
        fontFamily: 'Outfit',
      ),
    );

    painter.layout();
    painter.paint(
      canvas,
      Offset((w - painter.width) / 2, (h * 0.35) - (painter.height / 2)),
    );

    // Convert to Image
    final img = await pictureRecorder.endRecording().toImage(size, size);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);

    return BitmapDescriptor.fromBytes(data!.buffer.asUint8List());
  }
}
