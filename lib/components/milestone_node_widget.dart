import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class MilestoneNodeWidget extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onEdit;
  final VoidCallback onOpenTracker;
  final bool isDragOver;

  const MilestoneNodeWidget({
    super.key,
    required this.label,
    required this.color,
    required this.onEdit,
    required this.onOpenTracker,
    this.isDragOver = false,
  });

  @override
  Widget build(BuildContext context) {
    // AnimatedContainer allows the background/border to smoothly transition when an item hovers over it
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        // Darkens the background when hovered
        color: isDragOver ? color.withOpacity(0.4) : color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          // Makes the border thick and white when hovered so you clearly see the drop zone
          color: isDragOver ? Colors.white : color.withOpacity(0.5),
          width: isDragOver ? 3 : 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- HEADER ROW ---
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.folder_open_rounded, color: color, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    "Folder",
                    style: GoogleFonts.inter(
                      color: Colors.white54,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(
                  Icons.edit_rounded,
                  color: Colors.white54,
                  size: 16,
                ),
                onPressed: onEdit,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // --- TITLE AREA (Protected against overflow) ---
          // Expanded forces this section to only take up available remaining space
          Expanded(
            child: SingleChildScrollView(
              child: Text(
                label,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // --- BOTTOM ACTION / DROP TARGET (Strict Height) ---
          // Forcing an exact height of 36 ensures the hover state NEVER expands the box size
          SizedBox(
            width: double.infinity,
            height: 36,
            child: isDragOver
                ? Container(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      "Release to Drop",
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color.withOpacity(0.2),
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: color.withOpacity(0.5)),
                      ),
                    ),
                    onPressed: onOpenTracker,
                    child: Text(
                      "Open Folder",
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
