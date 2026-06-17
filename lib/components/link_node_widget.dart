import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class LinkNodeWidget extends StatelessWidget {
  final String url;
  final String label;
  final Color color;

  const LinkNodeWidget({
    super.key,
    required this.url,
    required this.label,
    required this.color,
  });

  Future<void> _launchUrl() async {
    String cleanUrl = url.trim();
    if (!cleanUrl.startsWith('http')) cleanUrl = 'https://$cleanUrl';
    await launchUrl(Uri.parse(cleanUrl), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    // Fixed height, constrained width
    return GestureDetector(
      onTap: _launchUrl,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color),
        ),
        child: Row(
          children: [
            Icon(Icons.link_rounded, color: color, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(color: Colors.white, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
