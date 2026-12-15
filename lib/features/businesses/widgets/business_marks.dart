import 'package:flutter/material.dart';

import '../../../core/providers/content_language.dart';
import '../../../core/theme/app_fonts.dart';
import '../models/business.dart';

/// The two marks any business card may carry (the client, 15 Dec):
/// "Sponsored" on a promoted business, so a paid place is labelled as one,
/// and "Open on Shabbat". The website's are in BizPills.tsx.
class SponsoredMark extends StatelessWidget {
  final bool small;
  const SponsoredMark({super.key, this.small = false});

  @override
  Widget build(BuildContext context) =>
      _Mark(_words('ממומן', 'Sponsored'), color: const Color(0xD91C1C1E), small: small);
}

class ShabbatMark extends StatelessWidget {
  final bool small;
  const ShabbatMark({super.key, this.small = false});

  @override
  Widget build(BuildContext context) =>
      _Mark(_words('פתוח בשבת', 'Open on Shabbat'), color: const Color(0xFF0033AC), small: small);
}

/// Both over a card's photograph, for a Stack: "Sponsored" in its top
/// corner, and "Open on Shabbat" at its foot — after [foot], the marks the
/// card already has there.
class BusinessMarks extends StatelessWidget {
  final Business business;
  final bool small;
  final double inset;
  final List<Widget> foot;

  /// On the left whichever way the page reads, for a card whose heart is
  /// always on the right.
  final bool left;
  const BusinessMarks(this.business, {super.key, this.small = false, this.inset = 12, this.foot = const [], this.left = false});

  @override
  Widget build(BuildContext context) {
    final row = [...foot, if (business.openOnShabbat) ShabbatMark(small: small)];
    return Positioned.fill(
      child: IgnorePointer(
        child: Padding(
          padding: EdgeInsets.all(inset),
          child: Stack(
            children: [
              if (business.isPromoted) Align(alignment: left ? Alignment.topLeft : AlignmentDirectional.topStart, child: SponsoredMark(small: small)),
              if (row.isNotEmpty)
                Align(
                  alignment: left ? Alignment.bottomLeft : AlignmentDirectional.bottomStart,
                  child: Wrap(spacing: 6, runSpacing: 4, children: row),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// In the language the cards' names are in: on a wide screen that is the
/// navbar's, which can differ from the app's own.
String _words(String he, String en) => contentInEnglish ? en : he;

class _Mark extends StatelessWidget {
  final String label;
  final Color color;
  final bool small;
  const _Mark(this.label, {required this.color, required this.small});

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 8, vertical: small ? 4 : 6),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(50)),
    child: Text(
      label,
      maxLines: 1,
      style: TextStyle(
        fontFamily: AppFonts.inter,
        fontSize: small ? 10 : 12,
        height: 1.21,
        fontWeight: FontWeight.w500,
        color: Colors.white,
      ),
    ),
  );
}
