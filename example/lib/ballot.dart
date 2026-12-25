import 'dart:convert';
import 'package:group_date_poll/poll.dart';

/// Save a single ballot, including an empty row after a voter clears all answers.
String encodeBallot(DatePoll poll, String voterId) =>
    jsonEncode({voterId: poll.toNames()[voterId] ?? {}});

/// Restore only this voter's answers, preserving current guests, slots and other votes.
DatePoll restoreBallot(DatePoll base, String voterId, String? raw) {
  if (raw == null) return base;
  final data = jsonDecode(raw);
  if (data is! Map<String, dynamic> ||
      data.length != 1 ||
      !data.containsKey(voterId)) {
    throw const FormatException('Expected a single ballot for this guest');
  }
  final saved = DatePoll.parseVotes(data);
  return DatePoll(
    guests: base.guests,
    slots: base.slots,
    ranking: base.ranking,
    ballots: {...base.ballots, voterId: saved[voterId]!},
  );
}
