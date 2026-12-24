// Keep compatibility with Flutter 3.24.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:group_date_poll/group_date_poll.dart';

void main() {
  var poll = DatePoll(
    guests: const [
      Guest('Lia', 'Lia', essential: true),
      Guest('Sam', 'Sam', essential: false),
      Guest('Noah', 'Noah', essential: false),
      Guest('Maya', 'Maya', essential: false),
      Guest('Kai', 'Kai', essential: false),
      Guest('Emi', 'Emi', essential: false),
    ],
    slots: [
      PollSlot('fri', "Fri, Jan 8 · 18:00", date: DateTime(2027, 1, 8)),
      PollSlot('sat', "Sat, Jan 9 · 19:00", date: DateTime(2027, 1, 9)),
      PollSlot('sun', "Sun, Jan 10 · 17:00", date: DateTime(2027, 1, 10)),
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
  runApp(MaterialApp(
      home: Scaffold(
          body: SafeArea(
    child: SingleChildScrollView(
        child: StatefulBuilder(
      builder: (context, update) => GroupDatePoll(
        poll: poll,
        voterId: 'Lia',
        layout: PollLayout.calendar,
        onChanged: (next) => update(() => poll = next),
      ),
    )),
  ))));
}
