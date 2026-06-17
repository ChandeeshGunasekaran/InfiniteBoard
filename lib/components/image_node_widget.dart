import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ImageNodeWidget extends StatelessWidget {
  final String filePath;
  final String label;
  final Color color;
  final VoidCallback onEdit;

  const ImageNodeWidget({
    super.key,
    required this.filePath,
    required this.label,
    required this.color,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // THE IMAGE (Fills the entire background)
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: filePath.startsWith('http')
              ? Image.network(filePath, fit: BoxFit.cover)
              : Image.file(File(filePath), fit: BoxFit.cover),
        ),

        // THE FLOATING TEXT LABEL (Constant size, ignores image scaling)
        Positioned(
          top: 12,
          left: 12,
          child: GestureDetector(
            onTap: onEdit,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.65),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white24, width: 1),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 4),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.edit_rounded,
                    color: Colors.white70,
                    size: 12,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
