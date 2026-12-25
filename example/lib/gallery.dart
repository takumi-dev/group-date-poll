// Use the legacy import for Flutter 3.24 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:group_date_poll/group_date_poll.dart';
import 'dinner.dart';
import 'gallery_style.dart';
import 'tickets.dart';
import 'vote_form.dart';
import 'timeline.dart';

/// Compare the README layouts using the same poll.
enum GalleryView {
  /// Default slot cards.
  cards,

  /// All guests and their votes.
  table,

  /// Available dates.
  calendar,

  /// Read-only results.
  results,

  /// Colors and labels.
  theme,

  /// Vote using icons.
  buttons,

  /// Cards that emphasize attendance.
  compact,

  /// Chronological timeline.
  timeline,

  /// Horizontally scrolling tickets.
  tickets,

  /// A chat view using only the ranking model.
  chat,

  /// Review and submit a ballot.
  vote,
}

const _green = Color(0xff086956);
const _teal = Color(0xff06675b);
const _purple = Color(0xff6643b4);
const _ink = Color(0xff16253d);
const _red = Color(0xffb23c42);
const _amber = Color(0xff865508);
const _plum = Color(0xffb9a2ff);

/// Override only the parts of the control that need to change.
Widget galleryPoll(GalleryView view, DatePoll poll,
    ValueChanged<DatePoll> update, ImageProvider<Object> faces) {
  if (view == GalleryView.vote)
    return VoteForm(poll: poll, onSubmit: (next) async => update(next));
  if (view == GalleryView.chat) return chatPoll(poll, update, faces);
  const labels = PollLabels(unanswered: 'Open');
  const themed = PollTheme(
    colors: {
      Vote.yes: Color(0xff9debc4),
      Vote.maybe: Color(0xffffd78e),
      Vote.no: Color(0xffffa5bd)
    },
    icons: {
      Vote.yes: Icons.done,
      Vote.maybe: Icons.schedule,
      Vote.no: Icons.close
    },
  );
  const matrix = PollTheme(colors: {
    Vote.yes: _green,
    Vote.maybe: _amber,
    Vote.no: _red
  }, icons: {
    Vote.yes: Icons.check_circle_rounded,
    Vote.maybe: Icons.help_rounded,
    Vote.no: Icons.cancel_rounded
  });
  final readOnly = view == GalleryView.results;
  return GroupDatePoll(
    poll: poll,
    voterId: readOnly ? null : 'Lia',
    onChanged: readOnly ? null : update,
    layout: switch (view) {
      GalleryView.table => PollLayout.table,
      GalleryView.calendar => PollLayout.calendar,
      _ => PollLayout.cards,
    },
    labels: view == GalleryView.theme
        ? const PollLabels(
            yes: 'In',
            maybe: 'Unsure',
            no: 'Out',
            best: 'Top pick',
            unanswered: 'Open',
            clear: 'Select a status to update your RSVP')
        : labels,
    theme: switch (view) {
      GalleryView.theme => themed,
      GalleryView.table => matrix,
      _ => const PollTheme(),
    },
    voteBuilder: switch (view) {
      GalleryView.buttons => reactionButton,
      GalleryView.timeline || GalleryView.table => iconVote,
      _ => null,
    },
    cardBuilder: view == GalleryView.compact ? compactCard : null,
    builder: switch (view) {
      GalleryView.timeline => (context, entries) =>
          dinnerTimeline(entries, labels, _purple, dinnerDays, dinnerTimes),
      GalleryView.tickets => (context, entries) => dinnerTickets(
          entries, poll, _ink, labels,
          avatar: (guest) =>
              portrait(faces, poll.guests.indexOf(guest), size: 32)),
      _ => null,
    },
  );
}

/// Compact vote buttons for tables and timelines.
Widget iconVote(BuildContext context, Tally tally, Vote vote, bool selected,
    VoidCallback toggle) {
  const colors = [Color(0xff116450), Color(0xff885907), Color(0xffa44440)];
  return IconButton(
    tooltip: vote.name,
    isSelected: selected,
    onPressed: toggle,
    style: IconButton.styleFrom(
      foregroundColor: selected ? Colors.white : colors[vote.index],
      backgroundColor: selected ? colors[vote.index] : const Color(0xffedf1f6),
    ),
    icon:
        Icon(const [Icons.check, Icons.question_mark, Icons.close][vote.index]),
  );
}

/// Expose the reaction label and selection state to screen readers.
Widget reactionButton(BuildContext context, Tally tally, Vote vote,
    bool selected, VoidCallback toggle) {
  final icons = [
    Icons.sentiment_very_satisfied_rounded,
    Icons.sentiment_neutral_rounded,
    Icons.sentiment_dissatisfied_rounded
  ];
  final color = [_green, _amber, _red][vote.index];
  return Semantics(
      selected: selected,
      child: TextButton.icon(
        style: TextButton.styleFrom(
            backgroundColor: selected ? color : const Color(0xfffff4ed),
            foregroundColor: selected ? Colors.white : color,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
        onPressed: toggle,
        icon: Icon(icons[vote.index], size: 23),
        label: Text(const ['Yes', 'Maybe', 'No'][vote.index]),
      ));
}

/// Compare dates and attendance while retaining the built-in voting controls.
Widget compactCard(BuildContext context, PollEntry entry) {
  final t = entry.tally;
  const rust = Color(0xffac4225);
  return Container(
    margin: const EdgeInsets.symmetric(vertical: 5),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
        color: entry.isBest ? const Color(0xffffefdb) : Colors.white,
        border:
            Border.all(color: entry.isBest ? rust : const Color(0xffeadfd4)),
        borderRadius: BorderRadius.circular(15)),
    child: Row(children: [
      SizedBox(
          width: 50,
          child: Column(children: [
            Text(dinnerDays[t.slot.id]!.substring(0, 3).toUpperCase(),
                style: const TextStyle(
                    color: rust,
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold)),
            Text('${t.slot.date!.day}',
                style: const TextStyle(
                    fontSize: 26, height: 1.2, fontWeight: FontWeight.bold)),
          ])),
      const SizedBox(width: 10),
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(dinnerTimes[t.slot.id]!,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 17))),
          if (entry.isBest)
            const Icon(Icons.star_rounded, color: rust, size: 20),
          const SizedBox(width: 8),
          const Icon(Icons.people_outline, size: 17),
          Text(' ${t.yes}'),
        ]),
        entry.controls ?? const SizedBox.shrink(),
      ])),
    ]),
  );
}

/// Embed a small availability picker in an existing conversation.
Widget chatPoll(
    DatePoll poll, ValueChanged<DatePoll> update, ImageProvider<Object> faces) {
  final winners = poll.best;
  Widget option(Tally t) {
    final selected = poll.ballots['Lia']?[t.slot.id] == Vote.yes;
    return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: FilledButton.tonal(
          style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              backgroundColor:
                  selected ? const Color(0xff175849) : const Color(0xffedf5f1),
              foregroundColor:
                  selected ? Colors.white : const Color(0xff1e493e),
              padding: const EdgeInsets.all(14)),
          onPressed: () => update(
              poll.withVote('Lia', t.slot.id, selected ? null : Vote.yes)),
          child: Row(children: [
            Icon(selected ? Icons.check_circle : Icons.circle_outlined,
                size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(t.slot.label)),
            if (winners.contains(t))
              const Icon(Icons.star_rounded,
                  color: Color(0xffffbd45), size: 19),
            Text(' ${t.yes}'),
          ]),
        ));
  }

  return Column(children: [
    Container(
        color: Colors.white,
        padding: const EdgeInsets.all(18),
        child: Row(children: [
          portraits(faces, [1, 3], size: 40),
          const SizedBox(width: 12),
          const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Supper club',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 19)),
                Text('6 members', style: TextStyle(color: _green)),
              ])),
        ])),
    const Padding(
        padding: EdgeInsets.only(top: 18, bottom: 12),
        child: Text('Today',
            style: TextStyle(fontWeight: FontWeight.bold, color: _teal))),
    Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 20, 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          portrait(faces, 1),
          const SizedBox(width: 8),
          Expanded(
              child: Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                    topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20))),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Sam   ·   12:30',
                  style: TextStyle(color: _green, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Pasta at my place?',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              const Text('Pick every night you can make.'),
              ...poll.tallies.map(option),
              const SizedBox(height: 12),
              portraits(
                  faces,
                  [
                    for (final (i, g) in poll.guests.indexed)
                      if (poll.ballots.containsKey(g.id)) i
                  ],
                  size: 28),
            ]),
          )),
        ])),
    Padding(
        padding: const EdgeInsets.fromLTRB(30, 0, 14, 20),
        child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Flexible(
              child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                      color: const Color(0xffc1ebd4),
                      borderRadius: BorderRadius.circular(20)),
                  child: const Text('I’ll bring dessert!',
                      style: TextStyle(fontSize: 15, color: _ink)))),
          const SizedBox(width: 8),
          portrait(faces, 0),
        ])),
  ]);
}

/// Display name used in menus and headings.
const titles = {
  GalleryView.cards: 'Availability',
  GalleryView.table: 'Guest responses',
  GalleryView.calendar: 'Choose a date',
  GalleryView.results: 'Poll results',
  GalleryView.theme: 'Can you make it?',
  GalleryView.buttons: 'Quick vote',
  GalleryView.compact: 'Dinner dates',
  GalleryView.timeline: 'Schedule',
  GalleryView.tickets: 'Dinner tickets',
  GalleryView.chat: 'Group chat',
  GalleryView.vote: 'Your invitation',
};

/// Show all slots on wide screens and scroll tables and tickets on phones.
double galleryWidth(GalleryView view) => switch (view) {
      GalleryView.table => 1000,
      GalleryView.tickets => 990,
      _ => 440,
    };

/// Share one poll across views with different presentation styles.
Widget galleryPanel(
    GalleryView view, DatePoll poll, ValueChanged<DatePoll> update,
    {ImageProvider<Object> art = const AssetImage('assets/pasta.png'),
    ImageProvider<Object> faces = const AssetImage('assets/guests.png'),
    ImageProvider<Object> lake = const AssetImage('assets/lake.png')}) {
  final child = galleryPoll(view, poll, update, faces);
  if (view == GalleryView.vote) return DinnerPanel(art: art, child: child);
  final accent = switch (view) {
    GalleryView.cards || GalleryView.results || GalleryView.chat => _teal,
    GalleryView.theme => _plum,
    GalleryView.calendar || GalleryView.timeline => _purple,
    GalleryView.compact || GalleryView.buttons => _red,
    _ => _ink,
  };
  final dark = view == GalleryView.theme;
  final best = poll.best.map((t) => t.slot.label).join('  /  ');
  final group = portraits(faces, [0, 1, 2, 3], size: 32);
  final content =
      Padding(padding: const EdgeInsets.fromLTRB(14, 4, 14, 18), child: child);
  Widget stack(Color background, List<Widget> parts) => ColoredBox(
      color: background,
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: parts));
  Widget icon(IconData data, Color color) => Container(
      padding: const EdgeInsets.all(12),
      decoration:
          BoxDecoration(color: color.withAlpha(34), shape: BoxShape.circle),
      child: Icon(data, color: color, size: 26));
  final panel = switch (view) {
    GalleryView.cards => showcase(
        const Color(0xffd8ebe3),
        stack(const Color(0xfff1f7f4), [
          Container(
              color: _teal,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('WEEKEND PLANS',
                        style: TextStyle(
                            color: Color(0xffb3f4cb),
                            fontSize: 11,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.bold)),
                    const Text('Dinner with friends',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            letterSpacing: -.7,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          portraits(faces, [0, 1, 2, 3, 4, 5],
                              rim: _teal, size: 32),
                          const Text('6 guests',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600)),
                        ]),
                  ])),
          const SizedBox(height: 10),
          content,
        ])),
    GalleryView.calendar => showcase(
        const Color(0xffe8e4f4),
        stack(Colors.white, [
          Image(
              image: lake,
              fit: BoxFit.cover,
              height: 128,
              excludeFromSemantics: true),
          eventHeading('JANUARY 2027', 'Lakeside picnic', _purple,
              trailing: group),
          const Divider(height: 1),
          content,
        ])),
    GalleryView.table => showcase(
        const Color(0xffe1e8f0),
        stack(Colors.white, [
          eventHeading('TEAM DINNER   /   6 GUESTS', 'Availability', _teal,
              trailing: group),
          child,
          Padding(
              padding: const EdgeInsets.all(20),
              child: Wrap(spacing: 10, runSpacing: 6, children: [
                const Icon(Icons.stars_rounded, color: _green, size: 20),
                Text(best.isEmpty ? 'Waiting for a match' : 'Best time   $best',
                    style: const TextStyle(
                        color: _teal, fontWeight: FontWeight.bold)),
              ])),
        ])),
    GalleryView.theme => showcase(
        const Color(0xff30294a),
        stack(const Color(0xff151526), [
          eventHeading('LISTENING PARTY', 'Midnight club', _plum,
              dark: true, trailing: icon(Icons.graphic_eq_rounded, _plum)),
          content,
        ])),
    GalleryView.buttons => showcase(
        const Color(0xffffe2d2),
        stack(const Color(0xfffff7f0), [
          eventHeading('QUICK POLL', 'Pizza after work?', _red,
              trailing: icon(Icons.local_pizza_rounded, _red)),
          content,
        ])),
    GalleryView.results => showcase(
        const Color(0xffdaeae6),
        stack(const Color(0xfff3f8f7), [
          eventHeading('DINNER POLL', 'Group results', _green, trailing: group),
          Container(
              margin: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: _teal, borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                const Icon(Icons.stars_rounded,
                    color: Color(0xffffd680), size: 30),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      const Text('RECOMMENDATION',
                          style: TextStyle(
                              letterSpacing: 1.2,
                              fontSize: 10,
                              color: Color(0xffc0f2da),
                              fontWeight: FontWeight.bold)),
                      Text(best.isEmpty ? 'No match yet' : best,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18)),
                    ])),
              ])),
          content,
        ])),
    GalleryView.compact => showcase(
        const Color(0xffebdfcf),
        stack(const Color(0xfffffaf3), [
          eventHeading('TABLE FOR SIX', 'Dinner dates', _red,
              trailing: icon(Icons.restaurant_rounded, _red)),
          content,
        ])),
    GalleryView.timeline => showcase(
        const Color(0xffe7e4f5),
        stack(const Color(0xfff8f6ff), [
          eventHeading('JAN 8 – 10', 'Evening run', _purple,
              trailing: icon(Icons.directions_run_rounded, _purple)),
          content,
        ])),
    GalleryView.tickets => showcase(
        const Color(0xffe0e3ef),
        stack(const Color(0xff192037), [
          eventHeading('DINNER CLUB    /    JANUARY 2027',
              'Choose your evening', const Color(0xffbdf6cf),
              dark: true,
              trailing: const Icon(Icons.confirmation_number_outlined,
                  color: Color(0xffbdf6cf), size: 35)),
          child,
        ])),
    GalleryView.chat => showcase(const Color(0xffd3e4df),
        ColoredBox(color: const Color(0xffe7f1eb), child: child)),
    GalleryView.vote => child,
  };
  return Builder(
      builder: (context) => Theme(
            key: ValueKey(view),
            data: galleryTheme(Theme.of(context), accent, dark: dark),
            child: panel,
          ));
}

void main() {
  var view = GalleryView.cards;
  var poll = dinnerPoll();
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: dinnerTheme(),
    home: StatefulBuilder(
        builder: (context, setState) => Scaffold(
              appBar: AppBar(
                  title: DropdownButton<GalleryView>(
                value: view,
                items: [
                  for (final v in GalleryView.values)
                    DropdownMenuItem(value: v, child: Text(titles[v]!))
                ],
                onChanged: (next) => setState(() => view = next ?? view),
              )),
              body: SingleChildScrollView(
                  child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: galleryWidth(view)),
                  child: galleryPanel(
                      view, poll, (next) => setState(() => poll = next)),
                ),
              )),
            )),
  ));
}
