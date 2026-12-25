// Use the legacy import for Flutter 3.24 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:group_date_poll/group_date_poll.dart';

/// Horizontally scrolling tickets with custom voting controls.
Widget dinnerTickets(
    List<PollEntry> entries, DatePoll poll, Color accent, PollLabels labels,
    {String style = 'label', Widget Function(Guest)? avatar}) {
  const ink = Color(0xff192037);
  const mint = Color(0xffbdf6cf);
  const faces = [Color(0xffffcd95), Color(0xffc6beff), Color(0xff9cdef8)];
  final captions = [labels.yes, labels.maybe, labels.no];

  Widget ticket(PollEntry entry) {
    final tally = entry.tally;
    final attending = poll.guests
        .where((g) => poll.ballots[g.id]?[tally.slot.id] == Vote.yes);
    final change = entry.onChanged;
    final status = entry.isBest
        ? labels.best
        : tally.vetoes.isNotEmpty
            ? labels.blocked
            : tally.pending.isNotEmpty
                ? labels.waiting
                : '${labels.yes} ${tally.yes}';

    Widget choice(Vote vote) {
      final selected = entry.selected == vote;
      final caption = captions[vote.index];
      return Expanded(
          child: Padding(
        padding: const EdgeInsets.all(2),
        child: Semantics(
          selected: selected,
          child: TextButton(
            style: TextButton.styleFrom(
              backgroundColor: selected ? accent : const Color(0xffedf0f6),
              foregroundColor: selected ? Colors.white : ink,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
            ),
            // Tap the selected option again to clear a vote in a custom control.
            onPressed:
                change == null ? null : () => change(selected ? null : vote),
            child: style == 'icons'
                ? Icon(
                    const [
                      Icons.check,
                      Icons.question_mark,
                      Icons.close
                    ][vote.index],
                    semanticLabel: caption,
                    size: 20)
                : Text(
                    style == 'symbols'
                        ? const ['○', '△', '×'][vote.index]
                        : caption,
                    semanticsLabel: caption,
                    textAlign: TextAlign.center),
          ),
        ),
      ));
    }

    return Container(
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          color: entry.isBest
              ? mint
              : tally.vetoes.isNotEmpty
                  ? const Color(0xffffd6b2)
                  : const Color(0xffd9d4ff),
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(entry.isBest ? Icons.stars : Icons.event_outlined,
                  color: ink, size: 19),
              const SizedBox(width: 7),
              Expanded(
                  child: Text(status,
                      style: const TextStyle(fontWeight: FontWeight.w600))),
              Text(
                  'N° ${(entries.indexOf(entry) + 1).toString().padLeft(2, "0")}',
                  style: const TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.3,
                      fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 14),
            Text(tally.slot.label,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ]),
        ),
        // Separate the ticket stub from the voting controls.
        Row(children: [
          const SizedBox(
              width: 10,
              height: 20,
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: ink,
                      borderRadius: BorderRadius.horizontal(
                          right: Radius.circular(10))))),
          const SizedBox(width: 5),
          for (var i = 0; i < 23; i++)
            Expanded(
                child: Container(
                    height: 1.5,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    color: const Color(0xffc5cad8))),
          const SizedBox(width: 5),
          const SizedBox(
              width: 10,
              height: 20,
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: ink,
                      borderRadius:
                          BorderRadius.horizontal(left: Radius.circular(10))))),
        ]),
        Padding(
            padding: const EdgeInsets.fromLTRB(16, 5, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${labels.yes}   ${tally.yes} / ${poll.guests.length}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(spacing: 4, runSpacing: 4, children: [
                  for (final g in attending)
                    Tooltip(
                        message: g.name,
                        child: avatar?.call(g) ??
                            CircleAvatar(
                              radius: 16,
                              foregroundColor: ink,
                              backgroundColor:
                                  faces[poll.guests.indexOf(g) % faces.length],
                              child: Text(g.name.isEmpty
                                  ? '?'
                                  : g.name.characters.first),
                            )),
                ]),
                if (change != null) ...[
                  const SizedBox(height: 14),
                  Row(children: Vote.values.map(choice).toList()),
                ],
              ],
            )),
      ]),
    );
  }

  return LayoutBuilder(builder: (context, constraints) {
    final width = (constraints.maxWidth - 56).clamp(200.0, 312.0).toDouble();
    return Material(
        color: ink,
        child: DefaultTextStyle(
          style: Theme.of(context)
              .textTheme
              .bodyMedium!
              .copyWith(color: ink, fontSize: 15),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(18, 4, 6, 22),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final entry in entries)
                SizedBox(width: width, child: ticket(entry)),
            ]),
          ),
        ));
  });
}
