import 'dart:math' as math;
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

/// A candidate with the same ranking and editing behavior as the built-in UI.
final class PollEntry {
  const PollEntry._(this.tally, this.isBest, this.selected, this.onChanged,
      this._buildControls);

  /// Counts, required guests and candidate details.
  final Tally tally;

  /// True for every tied winner.
  final bool isBest;

  /// The active guest's vote, or null if unanswered or read-only.
  final Vote? selected;

  /// Set a vote directly or pass null to clear it. Null for read-only results.
  final ValueChanged<Vote?>? onChanged;

  final Widget Function()? _buildControls;

  /// Standard toggles, including any [GroupDatePoll.voteBuilder] override.
  /// Returns null for read-only results.
  Widget? get controls => _buildControls?.call();
}

/// Replaces the whole presentation. Entries follow the input slot order.
typedef PollBuilder = Widget Function(
    BuildContext context, List<PollEntry> entries);

/// Replaces a candidate card in the cards and calendar layouts.
typedef PollCardBuilder = Widget Function(
    BuildContext context, PollEntry entry);

/// A controlled, non-scrolling list. Put large polls in a scrollable parent.
class GroupDatePoll extends StatelessWidget {
  /// Supply both [voterId] and [onChanged] for editing, or omit both for results.
  const GroupDatePoll(
      {super.key,
      required this.poll,
      this.voterId,
      this.layout = PollLayout.cards,
      this.theme = const PollTheme(),
      this.builder,
      this.cardBuilder,
      this.voteBuilder,
      this.onVoteChanged,
      this.onChanged,
      this.labels = const PollLabels()});

  /// Card, table or calendar presentation.
  final PollLayout layout;

  /// Per-response styles and card padding.
  final PollTheme theme;

  /// Own the entire UI, including hints. Overrides [layout] and [cardBuilder].
  final PollBuilder? builder;

  /// Replace just the candidate cards, retaining calendar navigation if used.
  final PollCardBuilder? cardBuilder;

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
    // Use the same update and notification order for built-in and custom controls.
    void change(Tally t, Vote? next) {
      onChanged!(poll.withVote(id!, t.slot.id, next));
      onVoteChanged?.call((guestId: id, slotId: t.slot.id, vote: next));
    }

    Widget choice(Tally t, Vote v) {
      final selected = poll.ballots[id]?[t.slot.id] == v;
      void toggle() => change(t, selected ? null : v);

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
              // Avoid drawing the default check mark over a custom icon.
              showCheckmark: icon == null ? null : false,
              checkmarkColor: ink,
              onSelected: (_) => toggle());
    }

    Widget title(Tally t) {
      final blocked = t.vetoes.isNotEmpty;
      final guests = blocked ? t.vetoes : t.pending;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t.slot.label, style: Theme.of(context).textTheme.titleMedium),
        if (top.contains(t) || guests.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(children: [
                Icon(
                    top.contains(t)
                        ? Icons.stars_rounded
                        : blocked
                            ? Icons.block_outlined
                            : Icons.schedule,
                    size: 15,
                    color: top.contains(t)
                        ? colors.primary
                        : colors.onSurfaceVariant),
                const SizedBox(width: 5),
                Flexible(
                    child: Text(
                        top.contains(t)
                            ? labels.best
                            : '${blocked ? labels.blocked : labels.waiting} · ${guests.map((g) => g.name).join(", ")}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: top.contains(t)
                                ? colors.primary
                                : colors.onSurfaceVariant,
                            fontWeight: top.contains(t)
                                ? FontWeight.bold
                                : FontWeight.w500))),
              ])),
      ]);
    }

    // Wrap each label and its count together on narrow screens.
    Widget counts(Tally t) => Wrap(spacing: 12, runSpacing: 4, children: [
          for (final (vote, count) in <(Vote?, int)>[
            (Vote.yes, t.yes),
            (Vote.maybe, t.maybe),
            (Vote.no, t.no),
            (null, t.unanswered)
          ])
            Text('${captions[vote] ?? labels.unanswered} $count',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant))
        ]);

    Widget buttons(Tally t) =>
        Wrap(spacing: 8, children: [for (final v in Vote.values) choice(t, v)]);
    PollEntry entry(Tally t) => PollEntry._(
        t,
        top.contains(t),
        poll.ballots[id]?[t.slot.id],
        id == null ? null : (vote) => change(t, vote),
        id == null ? null : () => buttons(t));

    if (builder != null) {
      return builder!(
          context, List<PollEntry>.unmodifiable(poll.tallies.map(entry)));
    }

    Widget card(Tally t) =>
        cardBuilder?.call(context, entry(t)) ??
        Card(
            key: ValueKey(t.slot.id),
            color: top.contains(t) ? colors.primaryContainer : colors.surface,
            child: Padding(
                padding: theme.padding,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title(t),
                      const SizedBox(height: 12),
                      ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                              value: t.yes / poll.guests.length,
                              semanticsLabel: labels.yes)),
                      const SizedBox(height: 5),
                      counts(t),
                      if (id != null) ...[const SizedBox(height: 6), buttons(t)]
                    ])));
    if (layout == PollLayout.table) {
      final tableTheme = DataTableTheme.of(context);
      Widget response(Vote? v) {
        final icon = theme.icons[v];
        final label = Text(captions[v] ?? labels.unanswered);
        if (icon == null) return label;
        return Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: theme.colors[v], size: 18),
          const SizedBox(width: 6),
          label,
        ]);
      }

      return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
              headingRowHeight: tableTheme.headingRowHeight ?? 110,
              dataRowMinHeight: tableTheme.dataRowMinHeight ??
                  math.min(56.0, tableTheme.dataRowMaxHeight ?? 56.0),
              dataRowMaxHeight: tableTheme.dataRowMaxHeight ??
                  math.max(110.0, tableTheme.dataRowMinHeight ?? 110.0),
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
                          : response(poll.ballots[g.id]?[t.slot.id]))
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
