import 'package:flutter/material.dart';

class AnchorNodeWidget extends StatelessWidget {
  final Color color;
  const AnchorNodeWidget({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    // Fixed, constant size to prevent overflow
    return SizedBox(
      width: 40,
      height: 40,
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 3),
        ),
        child: Center(
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
