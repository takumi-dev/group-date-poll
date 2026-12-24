# Group Date Poll

Pick a time a group can actually attend. Add a voting widget to a Flutter app or use the Dart ranking model on its own.

[Try the demo](https://takumi-dev.github.io/group-date-poll/) · [Copy the example](example/) · [日本語](README.ja.md) · [MIT](LICENSE)

Flutterアプリに日程投票を組み込めます。必須参加者の返事を考慮し、同率の候補をすべて表示します。

<img src="docs/widget.png" width="320" alt="Flutter poll with a pending Saturday and a confirmed Sunday">

## Try it in a minute

Choose cards, a guest table or a calendar. Override ranking and vote controls independently. Click **Copy code** in the demo to generate a runnable Flutter app from your current settings.

[Customization & API](docs/API.md) · [Generated example](example/lib/playground.dart) · [Benchmark](docs/API.md#reproduce-the-microbenchmark)

Click Lia’s Friday vote twice. The first click clears her No. The second confirms Friday and moves the recommendation from Saturday to Friday.

Open [the single HTML file](docs/index.html) locally in a modern browser after downloading it. No sign-in, build or server is needed for the demo.

## Use it in an app

Requires Flutter 3.24 or later and Dart 3.5 or later. Add the Git dependency to your pubspec and run `flutter pub get`.

```yaml
dependencies:
  group_date_poll:
    git:
      url: https://github.com/takumi-dev/group-date-poll.git
      ref: v0.1.0
```

```dart
import 'package:group_date_poll/group_date_poll.dart';

var poll = DatePoll(
  guests: const [Guest('lia', 'Lia', essential: true), Guest('sam', 'Sam')],
  slots: const [PollSlot('fri', 'Fri 18:00'), PollSlot('sat', 'Sat 19:00')],
)
    .withVote('sam', 'fri', Vote.yes)
    .withVote('lia', 'fri', Vote.maybe)
    .withVote('lia', 'sat', Vote.yes);

final choice = poll.best.single.slot.id; // sat
```

## Add the voting widget

Use a mutable State field such as `late DatePoll poll`. Initialize it in `initState`, then render the widget inside a scrollable parent. For the complete app see [main.dart](example/lib/main.dart).

```dart
GroupDatePoll(
  poll: poll,
  voterId: 'sam',
  onChanged: (next) => setState(() => poll = next),
)
```

For a results view, pass only `poll`. Supply `PollLabels` to localize the controls.

| Guest response | Required guest | Other guest |
| --- | --- | --- |
| Yes | Confirms attendance | Adds a confirmation |
| Maybe | Keeps the date pending | Breaks ties on confirmations |
| No | Blocks the date | Counts as unavailable |
| No response | Keeps the date pending | Counted separately |

A candidate needs at least one Yes and every required guest’s confirmation. Among eligible dates, Yes count wins, followed by Maybe count. `best` can be empty or contain multiple dates. `ranked` preserves the original order of exact ties. `tallies` always follows input order so the controls stay put while someone votes.

## Save responses

Use stable IDs. Localize date labels in the app. Serialize `poll.toNames()` with `jsonEncode` and restore ballots with `DatePoll.parseVotes`. Guest and slot definitions are stored separately. Call `withVote(id, slotId, null)` to retract a response.

The library has no server, identity system, calendar integration or network requests. Your app owns permissions, storage and conflict resolution. For concurrent edits, persist the one vote that changed, then rebuild from the authoritative state. The web demo uses this Dart model with a compact HTML table.

## Run the example

```sh
git clone https://github.com/takumi-dev/group-date-poll.git
cd group-date-poll/example
flutter pub get
flutter run -d chrome
```

## Develop

From the repository root, run the following checks.

```sh
flutter pub get
dart analyze --fatal-infos
flutter test
dart tool/build_demo.dart
```

Edit `tool/demo.html` or `tool/playground.dart` to change the web demo. The generated page lives in `docs/index.html`.

[Contribution guide](CONTRIBUTING.md) · [Starter issues](https://github.com/takumi-dev/group-date-poll/issues?q=is%3Aopen+label%3A%22good+first+issue%22) · [License](LICENSE)
