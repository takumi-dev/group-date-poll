import 'dart:convert';
import 'dart:js_interop';
import '../lib/poll.dart';

@JS('registerDemo')
external void registerDemo(JSFunction callback);

void main() {
  registerDemo(((JSString input) {
    final data = jsonDecode(input.toDart) as Map<String, dynamic>;
    final gs = (data['guests'] as List<dynamic>).cast<String>();
    final slots = (data['slots'] as List<dynamic>).cast<String>();
    final requiredIds = (data['required'] as List<dynamic>).cast<String>();
    final poll = DatePoll(
        guests:
            gs.map((id) => Guest(id, id, essential: requiredIds.contains(id))),
        slots: slots.map((id) => PollSlot(id, id)),
        ballots: DatePoll.parseVotes(data['ballots'] as Map<String, dynamic>));
    return jsonEncode({
      'best': poll.best.map((t) => t.slot.id).toList(),
      'results': {
        for (final t in poll.tallies)
          t.slot.id: [
            t.yes,
            t.maybe,
            t.no,
            t.unanswered,
            t.vetoes.map((g) => g.name).toList(),
            t.pending.map((g) => g.name).toList()
          ]
      }
    }).toJS;
  }).toJS);
}
