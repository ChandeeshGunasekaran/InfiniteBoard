import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TextNodeWidget extends StatelessWidget {
  final String text;
  final Color color;
  final VoidCallback onEdit;

  const TextNodeWidget({
    super.key,
    required this.text,
    required this.color,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      // --- FIX: Stretches to fill whatever width/height the canvas gives it ---
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: color.withOpacity(0.85),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white24),
      ),
      child: GestureDetector(
        onTap: onEdit,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Icon(
                  Icons.text_fields_rounded,
                  color: Colors.white54,
                  size: 16,
                ),
                Icon(Icons.edit, color: Colors.white38, size: 14),
              ],
            ),
            const SizedBox(height: 8),
            // Allows the text to scroll if you make the box too small
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  text,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
