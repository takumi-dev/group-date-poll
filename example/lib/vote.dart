// Use the legacy import for Flutter 3.24 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:group_date_poll/group_date_poll.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ballot.dart';
import 'dinner.dart';
import 'vote_form.dart';

void main() => runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: dinnerTheme(),
    home: const _Invitation()));

class _Invitation extends StatefulWidget {
  const _Invitation();

  @override
  State<_Invitation> createState() => _InvitationState();
}

class _InvitationState extends State<_Invitation> {
  // Keep ballots for different events, users and schema versions separate.
  static const key = 'pasta-night.2027-01.Lia.v1';
  final prefs = SharedPreferencesAsync();
  late Future<DatePoll> _initial = _load();

  Future<void> _save(DatePoll poll) =>
      prefs.setString(key, encodeBallot(poll, 'Lia'));

  Future<DatePoll> _load() async =>
      restoreBallot(invitation(), 'Lia', await prefs.getString(key));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
            child: Center(
                child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: DinnerPanel(
                // Use the saved ballot on a separate results page.
                child: answers(
                    readOnly: Uri.base.queryParameters['view'] == 'results')),
          ),
        ))),
      );

  Widget answers({bool readOnly = false}) => FutureBuilder<DatePoll>(
        future: _initial,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          // Avoid overwriting corrupt data with a blank ballot.
          if (snapshot.hasError) {
            return Column(children: [
              const Text('Could not load your answers.'),
              TextButton(
                  onPressed: () => setState(() => _initial = _load()),
                  child: const Text('Retry')),
            ]);
          }
          final poll = snapshot.requireData;
          if (readOnly) return GroupDatePoll(poll: poll);
          return VoteForm(
              poll: poll,
              restored: poll.ballots.containsKey('Lia'),
              onSubmit: _save);
        },
      );
}
