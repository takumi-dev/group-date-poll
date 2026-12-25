# Pick the smallest integration

[Open the playground](https://takumi-dev.github.io/group-date-poll/), change votes and required guests, then switch layouts. **Phone preview** shows the same data at 375 px on desktop. Use **Copy code** to paste the current layout, styling, labels and ballots into `lib/main.dart` after adding the package. The preview uses HTML. Its table lets you try every guest’s votes. The Flutter table scrolls horizontally and edits only the active guest. Set `voterId` to the signed-in guest's ID. [Runnable calendar source](../example/lib/playground.dart).

| Need | Public API |
| --- | --- |
| Business logic only | `DatePoll`, `Guest`, `PollSlot` and `Vote` from `package:group_date_poll/poll.dart` |
| Read results | `GroupDatePoll(poll: poll)` |
| Cards or a guest matrix | `PollLayout.cards` or `PollLayout.table` |
| Group candidates by day | `PollLayout.calendar` with `PollSlot.date` for every candidate. Use the viewer's civil date, never parse a localized label. |
| Listen to one vote | `onVoteChanged` receives a `VoteChange` record after `onChanged`. A null vote clears the entry. |
| Change chip appearance | `PollTheme.colors`, `icons` and `padding` or replace each control with `voteBuilder` |
| Customize response text | `PollLabels` |
| Replace each candidate card | `cardBuilder` in cards or calendar mode, retaining day selection |
| Replace the whole layout | `builder` receives all `PollEntry` objects in input order. Compare [Timeline](../example/lib/timeline.dart) with [Full custom](../example/lib/tickets.dart) in the demo. |
| Rank confirmed dates | `DatePoll(ranking: (a, b) => a.no.compareTo(b.no), ...)` puts fewer declines first within a tier. Return zero for ties. |

### Replace just the vote buttons

Keep `poll` in State as a mutable field. The supplied toggle handles selection and clearing.

```dart
GroupDatePoll(
  poll: poll,
  voterId: 'sam',
  onChanged: (value) => setState(() => poll = value),
  onVoteChanged: (edit) => saveVote(edit.guestId, edit.slotId, edit.vote),
  voteBuilder: (context, tally, vote, selected, toggle) => IconButton(
    tooltip: vote.name,
    onPressed: toggle,
    color: selected ? Theme.of(context).colorScheme.primary : null,
    icon: Icon(const {
      Vote.yes: Icons.check,
      Vote.maybe: Icons.help_outline,
      Vote.no: Icons.close,
    }[vote]),
  ),
)
```

Implement `saveVote` in the host. For built-in chips try `theme: const PollTheme(colors: {Vote.yes: Colors.green}, icons: {Vote.yes: Icons.done})`. The regular Material theme follows light and dark mode. Test contrast when overriding colors. The default chip captions are localized with `PollLabels`. A custom builder owns accessibility text.

### Build your own layout

The `builder` parameter replaces the layout, including the hint. It takes precedence over `layout` and `cardBuilder`. Here each result uses a custom heading with the existing vote controls.

```dart
GroupDatePoll(
  poll: poll,
  voterId: 'sam',
  onChanged: (next) => setState(() => poll = next),
  builder: (context, entries) => Column(
    children: [
      for (final entry in entries)
        ListTile(
          leading: Icon(entry.isBest ? Icons.star : Icons.event),
          title: Text(entry.tally.slot.label),
          subtitle: entry.controls,
        ),
    ],
  ),
)
```

Use `cardBuilder: (context, entry) => ...` to customize just one candidate at a time. Both builders receive the same data. `entry.controls` respects `voteBuilder`. For custom inputs, read `entry.selected` and call `entry.onChanged?.call(Vote.yes)` to set the vote or `entry.onChanged?.call(null)` to clear it. Each edit triggers the same parent callbacks as the built-in controls. In results mode, `controls`, `selected` and `onChanged` are null.

### Stable semantics

`Tally` exposes the slot, counts, required guest lists and `ready`. A custom comparator cannot make a blocked date eligible. For different eligibility rules, derive results from `poll.tallies` in your own UI. A new `withVote` snapshot retains the comparator. Serialization saves only vote names, so pass the comparator again when hydrating.

## Reproduce the microbenchmark

Run `dart tool/benchmark.dart` from the repository root. One local Apple Silicon Dart 3.14 run measured **418.52 µs per operation** for 100 guests × 30 slots, snapshot plus first ranking. This is the median of nine warm batches. It excludes browser decoding, Flutter rendering, file I/O and network time. Results vary with hardware, runtime and data.

## Compatibility

Keep the default options for existing integrations. New controls are opt-in. Check [the changelog](../CHANGELOG.md) before updating. Pin the Git tag in production. While the package is below 1.0, incompatible API changes will be called out in the next minor release. Patch releases are for compatible fixes.
