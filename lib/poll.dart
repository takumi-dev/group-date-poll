/// A missing map entry means the guest hasn't answered.
enum Vote {
  /// Available.
  yes,

  /// Tentative.
  maybe,

  /// Unavailable.
  no,
}

/// A person with a stable [id]. Names may repeat.
final class Guest {
  /// Set [essential] if this guest must be present.
  const Guest(this.id, this.name, {this.essential = false});

  /// Stable key for saved votes.
  final String id;

  /// Display name.
  final String name;

  /// A negative vote vetoes the date.
  final bool essential;
}

/// A candidate time. Format its label in the viewer's timezone.
final class PollSlot {
  /// Use a persistent ID such as a UTC instant, never a list index.
  const PollSlot(this.id, this.label, {this.date});

  /// Civil date in the viewer's timezone. Required only for calendar layout.
  final DateTime? date;

  /// Unique candidate ID.
  final String id;

  /// Localized date and time.
  final String label;
}

/// A summary for one candidate, in original guest order.
final class Tally {
  Tally._(this.slot, this._index, this.yes, this.maybe, this.no,
      this.unanswered, this.vetoes, this.pending);

  /// Date described by this tally.
  final PollSlot slot;
  final int _index;

  /// Confirmed count.
  final int yes;

  /// Tentative count.
  final int maybe;

  /// Unavailable count.
  final int no;

  /// Guests who haven't cast a vote here.
  final int unanswered;

  /// Required guests who said no.
  final List<Guest> vetoes;

  /// Required guests with no answer or a tentative answer.
  final List<Guest> pending;

  /// At least one confirmed guest and all required guests confirmed.
  bool get ready => vetoes.isEmpty && pending.isEmpty && yes > 0;
  int get _tier => vetoes.isNotEmpty
      ? 2
      : ready
          ? 0
          : 1;
  int _compare(Tally other) {
    for (final value in [
      _tier.compareTo(other._tier),
      other.yes.compareTo(yes),
      other.maybe.compareTo(maybe)
    ]) {
      if (value != 0) return value;
    }
    return 0;
  }
}

/// Immutable poll. Ballots are keyed first by guest ID, then by slot ID.
final class DatePoll {
  /// Takes a deep snapshot and rejects missing, duplicate and unknown IDs.
  DatePoll(
      {this.ranking,
      required Iterable<Guest> guests,
      required Iterable<PollSlot> slots,
      Map<String, Map<String, Vote>> ballots = const {}})
      : guests = List.unmodifiable(guests),
        slots = List.unmodifiable(slots),
        ballots = Map.unmodifiable({
          for (final entry in ballots.entries)
            if (entry.value.isNotEmpty)
              entry.key: Map<String, Vote>.unmodifiable(entry.value)
        }) {
    final guestsById = _validate(this.guests.map((g) => g.id));
    final slotsById = _validate(this.slots.map((s) => s.id));
    for (final entry in ballots.entries) {
      if (!guestsById.contains(entry.key) ||
          !slotsById.containsAll(entry.value.keys)) {
        throw ArgumentError('Unknown guest or date in ballots');
      }
    }
  }
  static Set<String> _validate(Iterable<String> ids) {
    final result = <String>{};
    for (final id in ids) {
      if (id.trim().isEmpty || !result.add(id)) {
        throw ArgumentError('IDs must be nonblank and unique');
      }
    }
    if (result.isEmpty) throw ArgumentError('Add at least one guest and date');
    return result;
  }

  /// Custom ordering within an eligibility tier. Return zero for a tie.
  /// Negative puts the first slot ahead. Required attendance is always respected.
  final Comparator<Tally>? ranking;
  int _order(Tally a, Tally b) => a._tier != b._tier
      ? a._tier.compareTo(b._tier)
      : ranking?.call(a, b) ?? a._compare(b);

  /// The people in the poll.
  final List<Guest> guests;

  /// Ordered candidate dates.
  final List<PollSlot> slots;

  /// Immutable votes. Absence is different from voting no.
  final Map<String, Map<String, Vote>> ballots;

  /// Return a new poll. A null [vote] clears a previous response.
  DatePoll withVote(String guestId, String slotId, Vote? vote) {
    if (!guests.any((g) => g.id == guestId) ||
        !slots.any((s) => s.id == slotId))
      throw ArgumentError('Unknown guest or date');
    final row = {...?ballots[guestId]};
    if (vote == null) {
      row.remove(slotId);
    } else {
      row[slotId] = vote;
    }
    return DatePoll(
        ranking: ranking,
        guests: guests,
        slots: slots,
        ballots: {...ballots, guestId: row});
  }

  /// A JSON-ready representation of votes only.
  Map<String, Map<String, String>> toNames() =>
      ballots.map((g, r) => MapEntry(g, r.map((k, v) => MapEntry(k, v.name))));

  /// Parse saved guest → date → vote names. Unknown vote names are errors.
  static Map<String, Map<String, Vote>> parseVotes(Map<String, dynamic> data) =>
      data.map((g, r) => MapEntry(
          g,
          (r as Map<String, dynamic>)
              .map((s, v) => MapEntry(s, Vote.values.byName(v as String)))));
  Tally _count(int index) {
    final slot = slots[index];
    int y = 0, m = 0, n = 0;
    final vetoes = <Guest>[], pending = <Guest>[];
    for (final g in guests) {
      final v = ballots[g.id]?[slot.id];
      if (v == Vote.yes) {
        y++;
      } else if (v == Vote.maybe) {
        m++;
      } else if (v == Vote.no) {
        n++;
      }
      if (g.essential && v != Vote.yes) {
        (v == Vote.no ? vetoes : pending).add(g);
      }
    }
    return Tally._(slot, index, y, m, n, guests.length - y - m - n,
        List.unmodifiable(vetoes), List.unmodifiable(pending));
  }

  /// Initial order, suitable for forms. No controls move as you vote.
  late final List<Tally> tallies =
      List.unmodifiable(List<Tally>.generate(slots.length, _count));

  /// Confirmed options first, then unresolved, then vetoed. Stable on ties.
  late final List<Tally> ranked =
      List.unmodifiable(<Tally>[...tallies]..sort((a, b) {
          final c = _order(a, b);
          return c == 0 ? a._index.compareTo(b._index) : c;
        }));

  /// All equally strong eligible choices, or an empty list. Never silently resolves a tie.
  List<Tally> get best => List.unmodifiable(
      ranked.where((t) => t.ready && _order(t, ranked.first) == 0));
}
