import 'package:flutter/material.dart';
import '../pages/infinite_canvas_model.dart';

class PhysicsStringPainter extends CustomPainter {
  final List<CanvasConnection> connections;
  final List<CanvasNote> notes;
  final Offset canvasVelocity; // Controls the sway physics

  PhysicsStringPainter({
    required this.connections,
    required this.notes,
    required this.canvasVelocity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var conn in connections) {
      final nodeA = notes.where((n) => n.id == conn.fromNodeId).firstOrNull;
      final nodeB = notes.where((n) => n.id == conn.toNodeId).firstOrNull;
      if (nodeA == null || nodeB == null) continue;

      // Find centers of the elements to attach the string (rough estimate of center)
      final p1 = Offset(nodeA.position.dx + 50, nodeA.position.dy + 50);
      final p2 = Offset(nodeB.position.dx + 50, nodeB.position.dy + 50);

      final distance = (p1 - p2).distance;
      final midPoint = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);

      // Physics calculation: Gravity Sag + Kinetic Sway
      // The further apart they are, the heavier the string sags.
      final sag = distance * 0.15;
      final controlPoint = Offset(
        midPoint.dx - (canvasVelocity.dx * 1.5), // Sways opposite to movement
        midPoint.dy + sag - (canvasVelocity.dy * 1.5),
      );

      final paint = Paint()
        ..color = conn.color
        ..strokeWidth = 3.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..quadraticBezierTo(controlPoint.dx, controlPoint.dy, p2.dx, p2.dy);

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant PhysicsStringPainter oldDelegate) => true;
}
