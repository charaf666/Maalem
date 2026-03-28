import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:showcaseview/showcaseview.dart';

/// Builds a premium tutorial tooltip with a functional "التالي" button.
Widget buildTutorialTooltip(BuildContext context, String title, String description, {bool isLast = false}) {
  return GestureDetector(
    onTap: () {
      // Advance to next step even if they tap outside the button but on the tooltip
      if (isLast) {
        ShowCaseWidget.of(context).dismiss();
      } else {
        ShowCaseWidget.of(context).next();
      }
    },
    child: Container(
      constraints: const BoxConstraints(maxWidth: 310),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Title
          Text(
            title,
            style: GoogleFonts.tajawal(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white),
          ),
          const SizedBox(height: 10),
          // Description
          Text(
            description,
            style: GoogleFonts.tajawal(fontSize: 13.5, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.8), height: 1.7),
          ),
          const SizedBox(height: 18),
          // "Next" / "Done" button
          Align(
            alignment: Alignment.centerLeft,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isLast ? 'انتهى' : 'التالي',
                      style: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      isLast ? Icons.check_circle_rounded : Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
