// Use the legacy import for Flutter 3.24 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:group_date_poll/group_date_poll.dart';
import 'dinner.dart';

const _blue = Color(0xff2849be);
const _ink = Color(0xff18294e);
const _muted = Color(0xff5b6b88);
const _names = ['Yes', 'Maybe', 'No'];
const _icons = [
  Icons.check_rounded,
  Icons.question_mark_rounded,
  Icons.close_rounded
];
const _colors = [Color(0xff09725b), Color(0xff995500), Color(0xffba3749)];
const _fills = [Color(0xffd6f5e8), Color(0xffffefc7), Color(0xffffe4e5)];

/// Clear only Lia's votes to start a new invitation.
DatePoll invitation() {
  final poll = dinnerPoll();
  return DatePoll(
      guests: poll.guests,
      slots: poll.slots,
      ballots: {...poll.ballots}..remove('Lia'));
}

/// Keep draft changes local to the form until the voter confirms.
class VoteForm extends StatefulWidget {
  /// Edit Lia's dinner ballot.
  const VoteForm(
      {super.key,
      required this.poll,
      required this.onSubmit,
      this.restored = false});

  /// Initialize the selection from the loaded ballot.
  final bool restored;

  /// All confirmed ballots.
  final DatePoll poll;

  /// Notify the parent after the vote is confirmed.
  final Future<void> Function(DatePoll) onSubmit;

  @override
  State<VoteForm> createState() => _VoteFormState();
}

class _VoteFormState extends State<VoteForm> {
  late DatePoll _draft = widget.poll;
  bool _saved = false;
  bool _busy = false;
  bool _failed = false;
  late bool _restored = widget.restored;

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.onSubmit(_draft);
      if (mounted) setState(() => _saved = true);
    } catch (_) {
      // Keep the draft after a failed save so the voter can retry.
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _draft.slots.length;
    final answered = _draft.ballots['Lia']?.length ?? 0;
    return GroupDatePoll(
      poll: _draft,
      voterId: 'Lia',
      onChanged: (value) => setState(() {
        _restored = false;
        _draft = value;
      }),
      builder: (context, entries) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(5, 9, 5, 14),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(_saved ? 'Votes saved' : 'When can you join?',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 21,
                            letterSpacing: -.6,
                            height: 1.25)),
                    const SizedBox(height: 4),
                    Text(
                        _saved
                            ? 'Your responses as Lia'
                            : _restored
                                ? 'Your saved answers are selected.'
                                : 'Lia, pick one answer for each date.',
                        style: const TextStyle(color: _muted)),
                  ])),
              if (_saved)
                const Icon(Icons.check_circle_rounded,
                    color: Color(0xff09725b), size: 38)
              else
                Stack(alignment: Alignment.center, children: [
                  SizedBox.square(
                      dimension: 42,
                      child: CircularProgressIndicator(
                          value: answered / total,
                          strokeWidth: 3,
                          backgroundColor: const Color(0xffdce2ef))),
                  Text('$answered/$total',
                      style: const TextStyle(
                          color: _blue, fontWeight: FontWeight.bold)),
                ]),
            ]),
          ),
          if (_saved) _recommendation(),
          for (final entry in entries) _candidate(entry),
          const SizedBox(height: 6),
          if (_failed)
            const Text(
                'Could not save. Your changes are still here. Try again.',
                style: TextStyle(color: Color(0xffba3749))),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: _blue,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                padding: const EdgeInsets.symmetric(vertical: 17)),
            onPressed: _saved
                ? () => setState(() => _saved = false)
                : _busy || answered != total
                    ? null
                    : _save,
            icon: Icon(
                _saved ? Icons.edit_outlined : Icons.check_circle_outline,
                size: 20),
            label: Text(
                _saved
                    ? 'Edit votes'
                    : _busy
                        ? 'Saving…'
                        : 'Save votes',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _recommendation() {
    // Show pending decisions and tied leaders explicitly.
    final dates = _draft.best.map((t) => t.slot.label);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: const Color(0xff193377),
          borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        const Icon(Icons.stars_rounded, color: Color(0xffffd56c), size: 32),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('GROUP PICK',
              style: TextStyle(
                  color: Color(0xffffda79),
                  fontSize: 11,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.bold)),
          Text(dates.isEmpty ? 'No confirmed date yet' : dates.join('\n'),
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18)),
        ])),
      ]),
    );
  }

  Widget _candidate(PollEntry entry) {
    final slot = entry.tally.slot;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xffe3e7f0))),
      child: Column(children: [
        Row(children: [
          Container(
            width: 46,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
                color: const Color(0xffeef2ff),
                borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              const Text('JAN',
                  style: TextStyle(
                      color: _blue,
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.bold)),
              Text('${slot.date!.day}',
                  style: const TextStyle(
                      color: _ink,
                      fontSize: 21,
                      height: 1.12,
                      fontWeight: FontWeight.w800)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(
                    const [
                      'Monday',
                      'Tuesday',
                      'Wednesday',
                      'Thursday',
                      'Friday',
                      'Saturday',
                      'Sunday'
                    ][slot.date!.weekday - 1],
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        height: 1.3,
                        letterSpacing: -.25)),
                Text(dinnerTimes[slot.id]!,
                    style: const TextStyle(color: _muted, fontSize: 14)),
              ])),
          if (_saved)
            _answer(entry, entry.selected!)
          else
            Text('${entry.tally.yes} going',
                style: const TextStyle(
                    fontSize: 12, color: _muted, fontWeight: FontWeight.w500)),
        ]),
        if (_saved)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    '${entry.tally.yes} going   ·   ${entry.tally.maybe} maybe   ·   ${entry.tally.no} out',
                    style: const TextStyle(color: _muted, fontSize: 13))),
          )
        else ...[
          const SizedBox(height: 12),
          Row(children: [
            for (final vote in Vote.values) ...[
              if (vote != Vote.yes) const SizedBox(width: 7),
              Expanded(child: _answer(entry, vote)),
            ],
          ]),
        ],
      ]),
    );
  }

  Widget _answer(PollEntry entry, Vote vote) {
    final i = vote.index;
    final chosen = entry.selected == vote;
    final color = chosen ? _colors[i] : _muted;
    final content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(_icons[i], color: color, size: 17),
          const SizedBox(width: 4),
          Flexible(
              child: Text(_names[i],
                  style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w600))),
        ]);
    if (_saved)
      return Container(
          width: 82,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
              color: _fills[i], borderRadius: BorderRadius.circular(12)),
          child: content);
    return Semantics(
        selected: chosen,
        child: TextButton(
          key: ValueKey('${entry.tally.slot.id}-${vote.name}'),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 2),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            backgroundColor: chosen ? _fills[i] : const Color(0xfff3f5fa),
            side: chosen ? BorderSide(color: color, width: 1.4) : null,
          ),
          onPressed:
              _busy ? null : () => entry.onChanged!(chosen ? null : vote),
          child: content,
        ));
  }
}
