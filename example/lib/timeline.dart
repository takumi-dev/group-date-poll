// Use the legacy import for Flutter 3.24 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:group_date_poll/group_date_poll.dart';

/// Rearrange the slots while keeping the standard voting controls.
Widget dinnerTimeline(List<PollEntry> entries, PollLabels labels, Color accent,
    Map<String, String> days, Map<String, String> times) {
  Widget stop(PollEntry entry) {
    final t = entry.tally;
    return IntrinsicHeight(
        child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
            width: 78,
            child: Column(children: [
              Text(days[t.slot.id]!),
              Text(times[t.slot.id]!,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.bold)),
            ])),
        Column(children: [
          Icon(
              entry.isBest
                  ? Icons.stars_rounded
                  : Icons.radio_button_checked_rounded,
              color: accent,
              size: 20),
          if (entry != entries.last)
            Expanded(
                child:
                    VerticalDivider(color: accent.withAlpha(60), thickness: 2)),
        ]),
        Expanded(
            child: Container(
          margin: const EdgeInsets.fromLTRB(10, 0, 0, 12),
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
          decoration: BoxDecoration(
              color: entry.isBest
                  ? Color.alphaBlend(accent.withAlpha(24), Colors.white)
                  : Colors.white,
              border: Border.all(
                  color: entry.isBest ? accent : const Color(0xffe7e5f2)),
              borderRadius: BorderRadius.circular(18)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (entry.isBest)
              Text(labels.best,
                  style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
            if (t.vetoes.isNotEmpty)
              Text(
                  '${labels.blocked} · ${t.vetoes.map((g) => g.name).join(", ")}')
            else if (t.pending.isNotEmpty)
              Text(
                  '${labels.waiting} · ${t.pending.map((g) => g.name).join(", ")}'),
            const SizedBox(height: 5),
            Text(
                '${labels.yes} ${t.yes} · ${labels.maybe} ${t.maybe} · ${labels.no} ${t.no}'),
            const SizedBox(height: 8),
            entry.controls ?? const SizedBox.shrink(),
          ]),
        )),
      ],
    ));
  }

  return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Column(children: entries.map(stop).toList()));
}
