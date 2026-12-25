// Use the legacy import for Flutter 3.24 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Crop six portraits from one sheet in dinnerPoll guest order.
Widget portrait(ImageProvider<Object> faces, int index, {double size = 36}) =>
    SizedBox.square(
        dimension: size,
        child: ClipOval(
            child: OverflowBox(
          alignment: Alignment((index % 3 - 1).toDouble(), index < 3 ? -1 : 1),
          minWidth: 3 * size,
          maxWidth: 3 * size,
          minHeight: 2 * size,
          maxHeight: 2 * size,
          child:
              Image(image: faces, fit: BoxFit.fill, excludeFromSemantics: true),
        )));

/// Stack only the selected guests in their original order.
Widget portraits(ImageProvider<Object> faces, Iterable<int> indices,
    {double size = 35, Color rim = Colors.white}) {
  final people = indices.toList();
  if (people.isEmpty) return const SizedBox.shrink();
  return SizedBox(
      height: size,
      width: size + (people.length - 1) * size * .72,
      child: Stack(children: [
        for (final (i, person) in people.indexed)
          Positioned(
              left: i * size * .72,
              child: DecoratedBox(
                decoration: BoxDecoration(color: rim, shape: BoxShape.circle),
                child: Padding(
                    padding: const EdgeInsets.all(1.5),
                    child: portrait(faces, person, size: size - 3)),
              )),
      ]));
}

/// Customize colors, spacing and typography independently of the ranking model.
ThemeData galleryTheme(ThemeData base, Color accent, {bool dark = false}) {
  final ink = dark ? const Color(0xfff6f4ff) : const Color(0xff172338);
  final secondary = dark ? const Color(0xffc2bed9) : const Color(0xff55637a);
  final surface = dark ? const Color(0xff24233b) : Colors.white;
  final preferred = Color.alphaBlend(accent.withAlpha(dark ? 43 : 24), surface);
  final colors = ColorScheme.fromSeed(
          seedColor: accent,
          brightness: dark ? Brightness.dark : Brightness.light)
      .copyWith(
          surface: surface,
          primary: accent,
          onSurface: ink,
          onSurfaceVariant: secondary,
          primaryContainer: preferred,
          surfaceTint: Colors.transparent,
          outlineVariant:
              dark ? const Color(0xff494665) : const Color(0xffe5eaf0));
  final text = base.textTheme.apply(bodyColor: ink, displayColor: ink);
  return base.copyWith(
    colorScheme: colors,
    textTheme: text.copyWith(
      titleMedium: text.titleMedium!.copyWith(
          fontSize: 17, letterSpacing: -.3, fontWeight: FontWeight.bold),
      bodySmall: text.bodySmall!.copyWith(height: 1.4, color: secondary),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: dark ? const Color(0xff373652) : const Color(0xffeff2f6),
      selectedColor: Color.alphaBlend(accent.withAlpha(54), surface),
      checkmarkColor: accent,
      labelStyle: base.textTheme.labelMedium!.copyWith(
          color: ink,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearMinHeight: 6,
        linearTrackColor:
            dark ? const Color(0xff403e5a) : const Color(0xffe3e8ef)),
    dataTableTheme: DataTableThemeData(
      dataRowMinHeight: 62,
      dataRowMaxHeight: 64,
      headingRowHeight: 84,
      columnSpacing: 26,
      horizontalMargin: 22,
      headingRowColor: const WidgetStatePropertyAll(Color(0xffeff4fa)),
      dataTextStyle: text.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}

/// Share spacing and corner radii across the gallery.
Widget showcase(Color background, Widget child, {double inset = 15}) =>
    Container(
        color: background,
        padding: EdgeInsets.all(inset),
        child:
            ClipRRect(borderRadius: BorderRadius.circular(24), child: child));

/// A compact event header with an optional illustration or guest photos.
Widget eventHeading(String category, String title, Color color,
        {Widget? trailing, bool dark = false}) =>
    Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(category,
              style: TextStyle(
                  color: color,
                  fontSize: 11,
                  letterSpacing: 1.45,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text(title,
              style: TextStyle(
                  color: dark ? Colors.white : const Color(0xff152039),
                  fontSize: 25,
                  height: 1.16,
                  letterSpacing: -.8,
                  fontWeight: FontWeight.w800)),
        ])),
        if (trailing != null) ...[const SizedBox(width: 8), trailing],
      ]),
    );
