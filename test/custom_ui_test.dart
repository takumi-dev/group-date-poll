// Use the legacy Material import for Flutter 3.24 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:group_date_poll/group_date_poll.dart';

void main() {
  final initial = DatePoll(guests: const [
    Guest('a', 'A'),
    Guest('b', 'B'),
  ], slots: [
    PollSlot('x', 'First', date: DateTime(2027, 1, 8)),
    PollSlot('y', 'Second', date: DateTime(2027, 1, 9)),
  ]).withVote('b', 'y', Vote.yes);

  testWidgets('custom layout keeps order, ties and edit notifications',
      (tester) async {
    var poll = initial;
    final events = <Object>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatefulBuilder(
                builder: (context, update) => GroupDatePoll(
                    poll: poll,
                    voterId: 'a',
                    onChanged: (next) {
                      events.add(next);
                      update(() => poll = next);
                    },
                    onVoteChanged: events.add,
                    builder: (context, entries) => Column(children: [
                          for (final entry in entries)
                            TextButton(
                                onPressed: () => entry.onChanged!(
                                    entry.selected == null ? Vote.yes : null),
                                child: Text(
                                    '${entry.tally.slot.id} ${entry.isBest}'))
                        ]))))));
    expect(find.byType(Card), findsNothing);
    expect(tester.getTopLeft(find.text('x false')).dy,
        lessThan(tester.getTopLeft(find.text('y true')).dy));
    await tester.tap(find.text('x false'));
    await tester.pumpAndSettle();
    expect(find.text('x true'), findsOneWidget);
    expect(find.text('y true'), findsOneWidget);
    expect(events, [poll, (guestId: 'a', slotId: 'x', vote: Vote.yes)]);
    events.clear();
    await tester.tap(find.text('x true'));
    await tester.pumpAndSettle();
    expect(events, [poll, (guestId: 'a', slotId: 'x', vote: null)]);
    expect(poll.ballots, initial.ballots);
  });

  testWidgets('calendar card reuses custom controls for the selected day',
      (tester) async {
    VoteChange? edit;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: GroupDatePoll(
                    poll: initial,
                    layout: PollLayout.calendar,
                    voterId: 'a',
                    onChanged: (_) {},
                    onVoteChanged: (e) => edit = e,
                    voteBuilder: (context, tally, vote, selected, toggle) =>
                        TextButton(
                            onPressed: toggle,
                            child: Text('${tally.slot.id}-${vote.name}')),
                    cardBuilder: (context, entry) => entry.controls!)))));
    expect(find.byType(Card), findsNothing);
    expect(find.text('x-no'), findsOneWidget);
    await tester.tap(find.text('9'));
    await tester.pumpAndSettle();
    expect(find.text('x-no'), findsNothing);
    await tester.tap(find.text('y-no'));
    expect(edit, (guestId: 'a', slotId: 'y', vote: Vote.no));
  });

  testWidgets('read-only entries expose no editing functions', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: GroupDatePoll(
            poll: initial,
            builder: (context, entries) {
              for (final entry in entries) {
                expect(entry.controls, isNull);
                expect(entry.onChanged, isNull);
                expect(entry.selected, isNull);
              }
              return Text(
                  entries.singleWhere((e) => e.isBest).tally.slot.label);
            })));
    expect(find.text('Second'), findsOneWidget);
  });
}
