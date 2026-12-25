// Use the legacy import for Flutter 3.24 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:group_date_poll/group_date_poll.dart';

/// Proposed dinner dates.
const dinnerDays = {
  'fri': 'Fri, Jan 8',
  'sat': 'Sat, Jan 9',
  'sun': 'Sun, Jan 10'
};

/// Start time for each proposed date.
const dinnerTimes = {'fri': '18:00', 'sat': '19:00', 'sun': '17:00'};

/// The initial dinner poll used by the demo.
DatePoll dinnerPoll() => DatePoll(
      guests: const [
        Guest('Lia', 'Lia', essential: true),
        Guest('Sam', 'Sam'),
        Guest('Noah', 'Noah'),
        Guest('Maya', 'Maya'),
        Guest('Kai', 'Kai'),
        Guest('Emi', 'Emi'),
      ],
      slots: [
        for (final (index, id) in dinnerDays.keys.indexed)
          PollSlot(id, '${dinnerDays[id]} · ${dinnerTimes[id]}',
              date: DateTime(2027, 1, 8 + index)),
      ],
      ballots: const {
        'Lia': {'fri': Vote.no, 'sat': Vote.yes, 'sun': Vote.maybe},
        'Sam': {'fri': Vote.yes, 'sat': Vote.yes, 'sun': Vote.yes},
        'Noah': {'fri': Vote.yes, 'sat': Vote.maybe, 'sun': Vote.yes},
        'Maya': {'fri': Vote.yes, 'sat': Vote.yes, 'sun': Vote.no},
        'Kai': {'fri': Vote.yes, 'sun': Vote.yes},
        'Emi': {'fri': Vote.maybe, 'sat': Vote.no},
      },
    );

/// Apply the app's colors and typography to the built-in voting controls.
ThemeData dinnerTheme({String? fontFamily}) {
  const ink = Color(0xff172445);
  const blue = Color(0xff2749bb);
  const muted = Color(0xff586580);
  final base = ThemeData(
      fontFamily: fontFamily,
      colorScheme: ColorScheme.fromSeed(seedColor: blue).copyWith(
          primary: blue,
          onSurface: ink,
          onSurfaceVariant: muted,
          surface: Colors.white,
          surfaceTint: Colors.transparent,
          surfaceContainerLow: Colors.white,
          primaryContainer: const Color(0xffe7efff),
          secondaryContainer: const Color(0xffd6e2ff),
          onSecondaryContainer: blue,
          outline: const Color(0xffc7d0e0),
          outlineVariant: const Color(0xffe4e7ef)));
  return base.copyWith(
    scaffoldBackgroundColor: const Color(0xffe3e9f5),
    textTheme: base.textTheme.copyWith(
      titleMedium: base.textTheme.titleMedium!.copyWith(
          fontWeight: FontWeight.w700, letterSpacing: -.4, fontSize: 17),
      bodyMedium: base.textTheme.bodyMedium!
          .copyWith(fontSize: 13, height: 1.55, letterSpacing: 0),
      bodySmall: base.textTheme.bodySmall!.copyWith(color: muted, height: 1.8),
    ),
    chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: const Color(0xfff0f3f9),
        selectedColor: const Color(0xffc8d9ff),
        labelStyle: base.textTheme.labelLarge!.copyWith(fontSize: 13)),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
        linearTrackColor: Color(0xffd6dff2), linearMinHeight: 5),
  );
}

/// An invitation that scales its illustration to the available width.
class DinnerPanel extends StatelessWidget {
  /// Omit [title] to show the invitation to guests.
  const DinnerPanel(
      {super.key,
      required this.child,
      this.title,
      this.art = const AssetImage('assets/pasta.png')});

  /// Voting controls or poll results.
  final Widget child;

  /// Heading for each example.
  final String? title;

  /// Illustration for the dinner invitation.
  final ImageProvider<Object> art;

  @override
  Widget build(BuildContext context) {
    final invite = title == null;
    const ink = Color(0xff152658);
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xfff8f9fd),
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
              color: Color(0x181b3268), blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, box) {
          final width = (box.maxWidth * (invite ? .42 : .30))
              .clamp(76.0, invite ? 176.0 : 120.0)
              .toDouble();
          return ColoredBox(
            color: invite ? const Color(0xffffefbf) : const Color(0xffffffff),
            child: Column(children: [
              if (invite)
                Row(
                    children: List.generate(
                        24,
                        (i) => Expanded(
                            child: Container(
                                height: 10,
                                color: i.isEven
                                    ? const Color(0xff3150bc)
                                    : const Color(0xfffdfbf3))))),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    20, invite ? 22 : 14, 6, invite ? 22 : 14),
                child: Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(invite ? 'DINNER INVITATION' : 'PASTA NIGHT',
                            style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.6,
                                color: Color(0xff3451aa))),
                        const SizedBox(height: 4),
                        Text(title ?? 'Pasta night',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: invite ? 32 : 24,
                                letterSpacing: -.9,
                                height: 1.12,
                                color: ink)),
                        const SizedBox(height: 8),
                        Row(children: [
                          Icon(
                              invite
                                  ? Icons.place_outlined
                                  : Icons.people_outline,
                              size: 16,
                              color: ink),
                          const SizedBox(width: 5),
                          Expanded(
                              child: Text(
                                  invite
                                      ? "Sam’s place"
                                      : '6 guests  ·  Jan 8–10',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: ink))),
                        ]),
                      ])),
                  Image(
                      image: art,
                      width: width,
                      height: width * 2 / 3,
                      excludeFromSemantics: true),
                ]),
              ),
            ]),
          );
        }),
        Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18), child: child),
      ]),
    );
  }
}
