import 'dart:async';
// Use the legacy import for Flutter 3.24 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:group_date_poll/group_date_poll.dart';
import '../example/lib/ballot.dart';
import '../example/lib/dinner.dart';
import '../example/lib/vote_form.dart';

void main() {
  test('restore only this guest over fresh responses', () {
    final fresh = invitation().withVote('Sam', 'sat', Vote.no);
    expect(restoreBallot(fresh, 'Lia', null), same(fresh));
    final raw = encodeBallot(dinnerPoll(), 'Lia');
    expect(raw, '{"Lia":{"fri":"no","sat":"yes","sun":"maybe"}}');
    final loaded = restoreBallot(fresh, 'Lia', raw);
    expect(loaded.ballots['Sam']!['sat'], Vote.no);
    expect(loaded.ballots['Lia'], dinnerPoll().ballots['Lia']);
    expect(loaded.best.single.slot.id, 'sat');
    expect(restoreBallot(loaded, 'Lia', encodeBallot(fresh, 'Lia')).ballots,
        fresh.ballots);
  });

  test('invalid or mismatched local data is not a blank ballot', () {
    for (final raw in [
      '{',
      '{"Sam":{}}',
      '{"Lia":{},"Sam":{}}',
      '{"Lia":{"fri":"invalid"}}',
      '{"Lia":{"old":"yes"}}'
    ]) {
      expect(() => restoreBallot(invitation(), 'Lia', raw), throwsA(anything));
    }
  });

  testWidgets('wait for save, keep draft on error and allow retry',
      (tester) async {
    final pending = Completer<void>();
    final attempts = <DatePoll>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      body: SingleChildScrollView(
          child: VoteForm(
        poll: dinnerPoll(),
        onSubmit: (poll) async {
          attempts.add(poll);
          if (attempts.length == 1) await pending.future;
        },
      )),
    )));
    await tester.tap(find.byKey(const ValueKey('fri-yes')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save votes'));
    await tester.pump();
    expect(find.text('Saving…'), findsOneWidget);
    expect(find.text('Votes saved'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('fri-no')));
    pending.completeError(Exception('storage unavailable'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save'), findsOneWidget);
    await tester.tap(find.text('Save votes'));
    await tester.pumpAndSettle();
    expect(attempts.length, 2);
    expect(attempts.last.ballots['Lia']!['fri'], Vote.yes);
    expect(find.text('Votes saved'), findsOneWidget);
  });
}
