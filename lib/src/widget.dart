// Keep compatibility with Flutter 3.24, before material_ui was split out.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../poll.dart';

/// Override the labels for localization.
final class PollLabels {
  /// English defaults.
  const PollLabels(
      {this.yes = 'Yes',
      this.maybe = 'Maybe',
      this.no = 'No',
      this.best = 'Best',
      this.waiting = 'Pending',
      this.blocked = 'Unavailable',
      this.unanswered = 'Unanswered',
      this.clear = 'Tap again to clear'});

  /// Available.
  final String yes;

  /// Tentative.
  final String maybe;

  /// Unavailable.
  final String no;

  /// Top date.
  final String best;

  /// Unconfirmed required guests.
  final String waiting;

  /// Vetoed dates.
  final String blocked;

  /// Missing answer.
  final String unanswered;

  /// Explains how to retract an answer.
  final String clear;
}

/// A controlled, non-scrolling list. Put large polls in a scrollable parent.
class GroupDatePoll extends StatelessWidget {
  /// Supply both [voterId] and [onChanged] for editing, or omit both for results.
  const GroupDatePoll(
      {super.key,
      required this.poll,
      this.voterId,
      this.onChanged,
      this.labels = const PollLabels()});

  /// Currently stored responses.
  final DatePoll poll;

  /// A known guest. Authorization belongs to the host application.
  final String? voterId;

  /// Persist or display the new poll in the parent.
  final ValueChanged<DatePoll>? onChanged;

  /// Localized strings.
  final PollLabels labels;
  @override
  Widget build(BuildContext context) {
    final id = voterId;
    if ((id == null) != (onChanged == null) ||
        (id != null && !poll.guests.any((g) => g.id == id)))
      throw ArgumentError('Supply a valid voterId and onChanged together');
    final top = poll.best.toSet();
    final captions = {
      Vote.yes: labels.yes,
      Vote.maybe: labels.maybe,
      Vote.no: labels.no
    };
    final colors = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (id != null)
        Text(labels.clear, style: Theme.of(context).textTheme.bodySmall),
      for (final t in poll.tallies)
        Card(
            key: ValueKey(t.slot.id),
            color: top.contains(t) ? colors.primaryContainer : colors.surface,
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.slot.label,
                          style: Theme.of(context).textTheme.titleMedium),
                      if (top.contains(t))
                        Text(labels.best,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      if (t.vetoes.isNotEmpty || t.pending.isNotEmpty)
                        Text(
                            '${t.vetoes.isNotEmpty ? labels.blocked : labels.waiting} · ${(t.vetoes.isNotEmpty ? t.vetoes : t.pending).map((g) => g.name).join(", ")}'),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                          value: t.yes / poll.guests.length,
                          semanticsLabel: labels.yes),
                      const SizedBox(height: 8),
                      Text(
                          '${labels.yes} ${t.yes}  ·  ${labels.maybe} ${t.maybe}  ·  ${labels.no} ${t.no}  ·  ${labels.unanswered} ${t.unanswered}'),
                      if (id != null)
                        Wrap(spacing: 8, children: [
                          for (final v in Vote.values)
                            ChoiceChip(
                              label: Text(captions[v]!),
                              selected: poll.ballots[id]?[t.slot.id] == v,
                              onSelected: (selected) => onChanged!(
                                  poll.withVote(
                                      id, t.slot.id, selected ? v : null)),
                            )
                        ]),
                    ])))
    ]);
  }
}
