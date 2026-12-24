// Keep compatibility with Flutter 3.24, before material_ui was split out.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:group_date_poll/group_date_poll.dart';

void main() => runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xff086657)),
    home: const _Meetup()));

class _Meetup extends StatefulWidget {
  const _Meetup();
  @override
  State<_Meetup> createState() => _MeetupState();
}

class _MeetupState extends State<_Meetup> {
  String voter = 'me';
  DatePoll poll = DatePoll(guests: const [
    Guest('me', 'You'),
    Guest('lia', 'Lia', essential: true),
    Guest('sam', 'Sam')
  ], slots: const [
    PollSlot('a', 'Friday · 18:00'),
    PollSlot('b', 'Saturday · 12:00'),
    PollSlot('c', 'Sunday · 17:00')
  ], ballots: const {
    'lia': {'a': Vote.yes, 'b': Vote.maybe, 'c': Vote.yes},
    'sam': {'a': Vote.no, 'b': Vote.yes, 'c': Vote.yes}
  });
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Team dinner')),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: ListView(padding: const EdgeInsets.all(18), children: [
                Wrap(spacing: 8, children: [
                  for (final g in poll.guests)
                    ChoiceChip(
                        label:
                            Text(g.essential ? '${g.name} (required)' : g.name),
                        selected: voter == g.id,
                        onSelected: (_) => setState(() => voter = g.id))
                ]),
                const SizedBox(height: 14),
                GroupDatePoll(
                    poll: poll,
                    voterId: voter,
                    onChanged: (p) => setState(() => poll = p))
              ]))));
}
