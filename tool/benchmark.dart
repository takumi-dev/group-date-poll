import '../lib/poll.dart';

/// Measure creation and first ranking of 100 guests across 30 slots.
void main() {
  final guests =
      List.generate(100, (i) => Guest('g$i', 'Guest $i', essential: i == 0));
  final slots = List.generate(30, (i) => PollSlot('s$i', 'Date $i'));
  final ballots = {
    for (final g in guests)
      g.id: {
        for (final s in slots)
          s.id:
              Vote.values[(s.id.length + g.id.length + s.id.codeUnitAt(1)) % 3]
      }
  };
  int run() =>
      DatePoll(guests: guests, slots: slots, ballots: ballots).best.length;
  measure(run);
}

// Median of nine batches, including snapshot construction.
/// Run a warm-up and report the median time per operation.
void measure(int Function() run) {
  int count = 0;
  for (int i = 0; i < 50; i++) {
    count += run();
  }
  final samples = <double>[];
  for (int b = 0; b < 9; b++) {
    final watch = Stopwatch()..start();
    for (int i = 0; i < 250; i++) {
      count += run();
    }
    watch.stop();
    samples.add(watch.elapsedMicroseconds / 250);
  }
  samples.sort();
  // ignore: avoid_print
  print('Median ${samples[4].toStringAsFixed(2)} us/op, checksum $count');
}
