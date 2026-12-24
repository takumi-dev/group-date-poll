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

/// Built-in presentations of the same ballot data.
enum PollLayout {
  /// One card per candidate.
  cards,

  /// A horizontally scrollable matrix of all guests.
  table,

  /// One month at a time, using the civil date of each slot.
  calendar,
}

/// Optional overrides applied on top of the app's Material theme.
class PollTheme {
  /// Supply a color or icon for any subset of votes.
  const PollTheme(
      {this.colors = const {},
      this.icons = const {},
      this.padding = const EdgeInsets.all(16)});

  /// Selected chip backgrounds, keyed by response.
  final Map<Vote, Color> colors;

  /// Leading icons on the default vote controls.
  final Map<Vote, IconData> icons;

  /// Card spacing around the contents.
  final EdgeInsetsGeometry padding;
}

/// One persisted edit. A null vote retracts the previous response.
typedef VoteChange = ({String guestId, String slotId, Vote? vote});

/// Replaces a single control, including its selected state and toggle behavior.
typedef VoteBuilder = Widget Function(BuildContext context, Tally tally,
    Vote vote, bool selected, VoidCallback toggle);

/// A controlled, non-scrolling list. Put large polls in a scrollable parent.
class GroupDatePoll extends StatelessWidget {
  /// Supply both [voterId] and [onChanged] for editing, or omit both for results.
  const GroupDatePoll(
      {super.key,
      required this.poll,
      this.voterId,
      this.layout = PollLayout.cards,
      this.theme = const PollTheme(),
      this.voteBuilder,
      this.onVoteChanged,
      this.onChanged,
      this.labels = const PollLabels()});

  /// Card, table or calendar presentation.
  final PollLayout layout;

  /// Per-response styles and card padding.
  final PollTheme theme;

  /// Optional replacement for a vote chip.
  final VoteBuilder? voteBuilder;

  /// Receives a single edit after onChanged.
  final ValueChanged<VoteChange>? onVoteChanged;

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
    Widget choice(Tally t, Vote v) {
      final selected = poll.ballots[id]?[t.slot.id] == v;
      void toggle() {
        final next = selected ? null : v;
        onChanged!(poll.withVote(id!, t.slot.id, next));
        onVoteChanged?.call((guestId: id, slotId: t.slot.id, vote: next));
      }

      final icon = theme.icons[v];
      final color = selected ? theme.colors[v] : null;
      final ink = color == null
          ? null
          : ThemeData.estimateBrightnessForColor(color) == Brightness.dark
              ? Colors.white
              : Colors.black;
      return voteBuilder?.call(context, t, v, selected, toggle) ??
          ChoiceChip(
              label: Text(captions[v]!, style: TextStyle(color: ink)),
              selected: selected,
              avatar: icon == null ? null : Icon(icon, size: 18, color: ink),
              selectedColor: color,
              checkmarkColor: ink,
              onSelected: (_) => toggle());
    }

    Widget title(Tally t) =>
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.slot.label, style: Theme.of(context).textTheme.titleMedium),
          if (top.contains(t))
            Text(labels.best,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          if (t.vetoes.isNotEmpty || t.pending.isNotEmpty)
            Text(
                '${t.vetoes.isNotEmpty ? labels.blocked : labels.waiting} · ${(t.vetoes.isNotEmpty ? t.vetoes : t.pending).map((g) => g.name).join(", ")}'),
        ]);
    Widget buttons(Tally t) =>
        Wrap(spacing: 8, children: [for (final v in Vote.values) choice(t, v)]);
    Widget card(Tally t) => Card(
        key: ValueKey(t.slot.id),
        color: top.contains(t) ? colors.primaryContainer : colors.surface,
        child: Padding(
            padding: theme.padding,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              title(t),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                  value: t.yes / poll.guests.length,
                  semanticsLabel: labels.yes),
              const SizedBox(height: 8),
              Text(
                  '${labels.yes} ${t.yes}  ·  ${labels.maybe} ${t.maybe}  ·  ${labels.no} ${t.no}  ·  ${labels.unanswered} ${t.unanswered}'),
              if (id != null) buttons(t)
            ])));
    if (layout == PollLayout.table) {
      return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
              headingRowHeight: 110,
              dataRowMinHeight: 56,
              dataRowMaxHeight: 110,
              columns: [
                DataColumn(label: Text(id == null ? '' : labels.clear)),
                for (final t in poll.tallies)
                  DataColumn(
                      label: SizedBox(
                          width: 230,
                          child: SingleChildScrollView(child: title(t))))
              ],
              rows: [
                for (final g in poll.guests)
                  DataRow(key: ValueKey(g.id), cells: [
                    DataCell(Text(g.name)),
                    for (final t in poll.tallies)
                      DataCell(g.id == id
                          ? SizedBox(
                              width: 230,
                              child: SingleChildScrollView(child: buttons(t)))
                          : Text(captions[poll.ballots[g.id]?[t.slot.id]] ??
                              labels.unanswered))
                  ])
              ]));
    }
    if (layout == PollLayout.calendar) {
      if (poll.slots.any((s) => s.date == null))
        throw ArgumentError('Calendar layout needs a date for each slot');
      return _Calendar(
          tallies: poll.tallies,
          card: card,
          hint: id == null ? null : labels.clear);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (id != null)
        Text(labels.clear, style: Theme.of(context).textTheme.bodySmall),
      for (final t in poll.tallies) card(t)
    ]);
  }
}

class _Calendar extends StatefulWidget {
  const _Calendar(
      {required this.tallies, required this.card, required this.hint});
  final List<Tally> tallies;
  final Widget Function(Tally) card;
  final String? hint;
  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  DateTime? _day;
  @override
  Widget build(BuildContext context) {
    final days = widget.tallies
        .map((t) => DateUtils.dateOnly(t.slot.date!))
        .toSet()
        .toList()
      ..sort();
    final day = days.contains(_day) ? _day! : days.first;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      CalendarDatePicker(
          key: ValueKey(Object.hashAll(days)),
          initialDate: day,
          firstDate: days.first,
          lastDate: days.last,
          selectableDayPredicate: days.contains,
          onDateChanged: (value) => setState(() => _day = value)),
      if (widget.hint != null) Text(widget.hint!),
      for (final t in widget.tallies)
        if (DateUtils.isSameDay(day, t.slot.date)) widget.card(t)
    ]);
  }
}
