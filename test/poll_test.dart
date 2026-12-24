import 'dart:convert';
import 'dart:math';
// Keep compatibility with Flutter 3.24, before material_ui was split out.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:group_date_poll/group_date_poll.dart';

void main() {
  const a = Guest('a', 'Sam', essential: true), b = Guest('b', 'Sam');
  const x = PollSlot('x', 'One'), y = PollSlot('y', 'Two');
  final empty = DatePoll(guests: const [a, b], slots: const [x, y]);
  test('missing, maybe and veto are distinct', () {
    final p = empty.withVote('b', 'x', Vote.yes);
    expect(p.best, isEmpty);
    expect(p.tallies.first.pending, [a]);
    expect(p.withVote('a', 'x', Vote.maybe).best, isEmpty);
    expect(p.withVote('a', 'x', Vote.no).tallies.first.vetoes, [a]);
    expect(p.withVote('a', 'x', Vote.yes).best.single.slot, x);
    expect(p.withVote('b', 'x', null).ballots, isEmpty);
    expect(empty.ballots, isEmpty);
  });
  test('ties are preserved and tentatives break equal confirmations', () {
    final p = empty.withVote('a', 'x', Vote.yes).withVote('a', 'y', Vote.yes);
    expect(p.best.map((t) => t.slot), [x, y]);
    expect(p.withVote('b', 'y', Vote.maybe).best.single.slot, y);
  });
  test('ballots survive a JSON round trip and are immutable', () {
    final p = empty.withVote('a', 'x', Vote.no);
    expect(
        DatePoll.parseVotes(
            jsonDecode(jsonEncode(p.toNames())) as Map<String, dynamic>),
        p.ballots);
    expect(() => p.ballots['a']!.clear(), throwsUnsupportedError);
    expect(
        () => DatePoll.parseVotes({
              'a': {'x': 'bad'}
            }),
        throwsArgumentError);
  });
  test('bad identifiers are rejected', () {
    expect(() => DatePoll(guests: const [a, a], slots: const [x]),
        throwsArgumentError);
    expect(() => DatePoll(guests: const [a], slots: const [x, x]),
        throwsArgumentError);
    expect(() => empty.withVote('b', 'missing', null), throwsArgumentError);
    expect(
        () => DatePoll(guests: const [
              a
            ], slots: const [
              x
            ], ballots: const {
              'b': {'x': Vote.no}
            }),
        throwsArgumentError);
  });
  test('500 seeded polls conserve votes and never pick a required absence', () {
    final rng = Random(820);
    for (int i = 0; i < 500; i++) {
      var p = empty;
      for (final g in p.guests) {
        for (final s in p.slots) {
          p = p.withVote(g.id, s.id, [...Vote.values, null][rng.nextInt(4)]);
        }
      }
      for (final t in p.tallies) {
        expect(t.yes + t.maybe + t.no + t.unanswered, 2);
      }
      for (final t in p.best) {
        expect(p.ballots['a']?[t.slot.id], Vote.yes);
      }
      expect(
          p.best.isEmpty, !(p.ballots['a']?.containsValue(Vote.yes) ?? false));
    }
  });
  testWidgets('vote and clear on a narrow screen', (tester) async {
    var p = empty;
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: Scaffold(
            body: SingleChildScrollView(
                child: SizedBox(
                    width: 270,
                    child: StatefulBuilder(
                        builder: (c, set) => GroupDatePoll(
                            poll: p,
                            voterId: 'a',
                            onChanged: (v) => set(() => p = v))))))));
    await tester.tap(find.byType(ChoiceChip).first);
    await tester.pumpAndSettle();
    expect(p.best.single.slot, x);
    await tester.tap(find.byType(ChoiceChip).first);
    await tester.pumpAndSettle();
    expect(p.ballots, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('read-only mode has no chips', (tester) async {
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: Scaffold(body: GroupDatePoll(poll: empty))));
    expect(find.byType(ChoiceChip), findsNothing);
  });
}
