# Group Date Poll

Collect availability in a Flutter app and rank dates by turnout and the responses of required guests.

[Single-file app](#use-it-in-an-app) · [UI recipes](#ui-recipes) · [Try the demo](https://takumi-dev.github.io/group-date-poll/) · [Copy the example](example/) · [日本語](README.ja.md) · [MIT](LICENSE)

## Save an RSVP and reopen it

Lia is required for pasta night. Pick **No** for Friday, **Yes** for Saturday and **Maybe** for Sunday. Saturday at 19:00 is the only time Lia can confirm.

| 1. Choose three answers | 2. Save and see results | 3. Reload and edit |
| --- | --- | --- |
| <img src="docs/gallery/vote.png" width="300" alt="All dates answered, Save votes enabled"> | <img src="docs/gallery/saved.png" width="300" alt="Saturday recommended with counts and Edit votes"> | <img src="docs/gallery/restored.png" width="300" alt="The form with all three saved choices selected"> |

Run from the repository root. Tap **Save votes**, then reload the same tab to see the saved choices. Change Friday to **Yes** and save again. Five people can now come on Friday, so the recommendation moves to Friday at 18:00.

```sh
cd example
flutter pub get
flutter run -d chrome --web-port=8765 -t lib/vote.dart
```

**To see results only**, open `/?view=results` on the same origin after saving (for example, `http://localhost:8765/?view=results`). This reads the same data without voting controls. Remove the query to edit again.

<details>
<summary>Read-only results loaded from storage</summary>

<img src="docs/gallery/loaded-results.png" width="350" alt="Friday blocked, Saturday recommended, Sunday pending">

</details>

This invitation uses `shared_preferences`. It stores Lia’s answers on this device. On web, use the same browser profile, host and port. The other five guests are sample data. There is no cross-device sync.

[Storage and loading](example/lib/vote.dart) · [Voting form](example/lib/vote_form.dart) · [JSON conversion](example/lib/ballot.dart) · [UI recipes](#ui-recipes) · [Installation](#use-it-in-an-app)

## Use it in an app

### A complete voting app in one file

This version of the invitation uses **two guests, built-in cards and a Save button**. It needs no images or example files. The page owns the draft `poll`. The voting controls, counts and save action all use that same value.

| When | What the app does | What the guest sees |
| --- | --- | --- |
| The page opens | `load()` creates a `DatePoll` from Sam’s responses and Lia’s saved answers | A blank ballot for Lia on first use, saved choices on later visits |
| Lia taps a choice | `GroupDatePoll` → `onChanged` → `update(next)` → `setState` | Choices and recommendations update immediately. Storage stays unchanged |
| Lia presses **Save** | `save()` writes only Lia’s answers as JSON on this device | **Saved** on success, or the draft stays available for retry |
| The results page opens | The same `load()` supplies `GroupDatePoll(poll: poll)` | Saved totals without editing controls |

**1. Add dependencies.** Use Flutter 3.24 or later and Dart 3.5 or later. With your app and this checkout side by side, add these entries under `dependencies` in the app’s `pubspec.yaml`. This example uses `shared_preferences` for local storage. Omit it if you supply your own storage.

```yaml
dependencies:
  group_date_poll:
    path: ../group-date-poll
  shared_preferences: ^2.5.3
```

<details>
<summary>Install the tagged release from Git</summary>

Use this dependency for the tagged release. Use the local `path` above to try the builders shown here.

```yaml
  group_date_poll:
    git:
      url: https://github.com/takumi-dev/group-date-poll.git
      ref: v0.1.0
```

</details>

**2. Paste this into your app’s `lib/main.dart`.** The file runs as written. For your app, set `voter` to the signed-in guest’s ID and replace the guests, dates and Sam’s responses in `load()` with your data.

```dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:group_date_poll/group_date_poll.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MaterialApp(home: PollPage()));

class PollPage extends StatefulWidget {
  const PollPage({super.key});

  @override
  State<PollPage> createState() => _PollPageState();
}

class _PollPageState extends State<PollPage> {
  static const voter = 'Lia';
  static const storageKey = 'dinner.2027-01.$voter.v1';
  final prefs = SharedPreferencesAsync();
  final readOnly = Uri.base.queryParameters['view'] == 'results';

  late Future<void> ready = load(); // Load once when the page opens.
  late DatePoll poll;
  bool saving = false;

  // 1. Merge the saved row into the current guest list and dates.
  Future<void> load() async {
    final raw = await prefs.getString(storageKey);
    final saved = raw == null
        ? <String, Map<String, Vote>>{}
        : DatePoll.parseVotes(jsonDecode(raw) as Map<String, dynamic>);

    poll = DatePoll(
      guests: const [Guest(voter, 'Lia', essential: true), Guest('Sam', 'Sam')],
      slots: [
        PollSlot('fri', 'Fri 18:00', date: DateTime(2027, 1, 8)),
        PollSlot('sat', 'Sat 19:00', date: DateTime(2027, 1, 9)),
        PollSlot('sun', 'Sun 17:00', date: DateTime(2027, 1, 10)),
      ],
      ballots: {
        'Sam': {'fri': Vote.yes, 'sat': Vote.maybe, 'sun': Vote.no},
        if (raw != null) voter: saved[voter]!,
      },
    );
  }

  // 2. Replace the draft on each tap.
  void update(DatePoll next) => setState(() => poll = next);

  Widget cards() => GroupDatePoll(
    poll: poll, voterId: voter, onChanged: update,
  );

  // 3. Write only this guest’s answers when they press Save.
  Future<void> save() async {
    setState(() => saving = true);
    try {
      final json = jsonEncode({voter: poll.toNames()[voter] ?? {}});
      await prefs.setString(storageKey, json);
      if (mounted) showMessage('Saved');
    } catch (_) {
      if (mounted) showMessage('Save failed. Try again.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void showMessage(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  // 4. After loading, show either results or the editor.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Team dinner')),
    body: FutureBuilder<void>(
      future: ready,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: TextButton(
            onPressed: () => setState(() => ready = load()),
            child: const Text('Load failed. Retry'),
          ));
        }
        return ListView(padding: const EdgeInsets.all(16), children: [
          if (readOnly)
            GroupDatePoll(poll: poll)
          else ...[
            AbsorbPointer(absorbing: saving, child: cards()), // Swap the UI here
            FilledButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'Saving…' : 'Save'),
            ),
          ],
        ]);
      },
    ),
  );
}
```

**3. Check what persists.** From the app root, run the following commands.

```sh
flutter pub get
flutter run -d chrome --web-port=8766
```

- Choose **No** on Friday, **Yes** on Saturday and **Maybe** on Sunday. Saturday is **Best**. Press **Save**.
- Change Friday to **Yes**. Sam can come too, so Friday becomes **Best**. Reload without saving this change. Friday returns to the saved **No**.
- Open `/?view=results` on the same origin. Saturday is **Best** on the results page. Return to the original URL to edit.

In a mobile app, set `readOnly` from a screen argument or the guest’s editing permissions. Use `final readOnly = true;` to try the results screen directly.

### How the illustrated invitation splits up the same work

The single-file app accepts partial answers. The invitation at the top requires a choice for every date before saving.

| Single-file app | Invitation source | Responsibility |
| --- | --- | --- |
| Initial data in `load()` | [dinner.dart](example/lib/dinner.dart) and [`invitation()`](example/lib/vote_form.dart) | Set up six guests and three dates and clear only Lia’s row |
| `cards()` and `update()` | [vote_form.dart](example/lib/vote_form.dart) | Render entries with `builder`, update the draft via `onChanged` and call `await widget.onSubmit(_draft)` on save |
| `build()`, `load()` and `save()` | [vote.dart](example/lib/vote.dart) | Read and write device storage, retry failed loads and choose between editor and results |
| JSON conversion | [ballot.dart](example/lib/ballot.dart) | Save one row with `encodeBallot` and merge it into the current poll with `restoreBallot` |

**Stored data.** The first three choices produce this JSON. Display names and date labels live elsewhere. Reuse the same guest and slot IDs on load and scope storage keys by event, guest and format version.

```json
{"Lia":{"fri":"no","sat":"yes","sun":"maybe"}}
```

**For shared polls**, handle authentication and networking in your app. On submit, send only this guest’s row and refresh from the server. For immediate saves, use [`onVoteChanged`](docs/API.md#replace-just-the-vote-buttons) to send just `guestId`, `slotId` and `vote`. A `null` vote deletes the response.

## UI recipes

Use `layout` to switch built-in views, `voteBuilder` for controls, `cardBuilder` for one candidate or `builder` for the entire layout. An existing chat UI can use just `DatePoll`.

[Run all 11 views](#run-the-gallery) · [Full custom demo](https://takumi-dev.github.io/group-date-poll/?lang=en&layout=custom) · [Phone preview](docs/phone-preview.png)

### Swap the view in the running app

Add the method you want next to `cards()` inside `_PollPageState` in the [single-file app](#use-it-in-an-app). For example, add `calendar()` and **change `child: cards()` to `child: calendar()`** in `build()`. Every editor shares `poll` and `update`, so loading and saving stay the same.

| Screen | Method to call | What changes |
| --- | --- | --- |
| Cards, calendar or table | [`cards()`](#use-it-in-an-app) / [`calendar()`](#built-in-cards-and-calendar) / [`table()`](#find-unanswered-dates-in-a-table) | `layout` |
| Colors and labels or custom buttons | [`listeningParty()`](#change-labels-colors-or-voting-controls) / [`pizza()`](#change-labels-colors-or-voting-controls) | `theme` and `labels` / `voteBuilder` |
| A headcount for each date | [`booking()`](#share-results-or-compare-headcounts) | `cardBuilder` |
| Timeline or swipeable tickets | [`runSchedule()`](#custom-layouts-and-embedded-polls) / [`tickets()`](#fully-custom-swipeable-tickets) | `builder` |
| Multiple dates in a chat | [`chatOptions()`](#custom-layouts-and-embedded-polls) | `DatePoll.withVote` |
| Read-only summary | [`results()`](#share-results-or-compare-headcounts) | Replace `GroupDatePoll(poll: poll)` directly under `if (readOnly)` |

The methods below focus on the voting interactions. The screenshots show the six-person gallery with its own headers and illustrations. Counts will differ in the two-person app.

<details>
<summary>Run the exact screens with headers and artwork</summary>

[Launch the gallery](#run-the-gallery) and use the menu at the top. In [gallery.dart](example/lib/gallery.dart), `galleryPanel` builds the whole screen and `galleryPoll` builds the voting area. [gallery_style.dart](example/lib/gallery_style.dart) supplies themes and avatars.

</details>

### Built-in cards and calendar

| Dinner with friends | Pick a picnic date |
| --- | --- |
| <img src="docs/gallery/cards.png" width="350" alt="Dinner with friends"> | <img src="docs/gallery/calendar.png" width="350" alt="Pick a picnic date"> |
| Let guests check turnout as they vote. Change Friday from **No** to **Yes** to move the pick from Saturday to Friday. The single-file app uses `cards()` for this default view. | Tap the 9th to see Saturday’s options. Give each `PollSlot` a local date such as `date: DateTime(2027, 1, 9)`. Multiple times on that day appear together. |

```dart
Widget calendar() => GroupDatePoll(
  poll: poll, voterId: voter, onChanged: update,
  layout: PollLayout.calendar,
);
```

### Find unanswered dates in a table

<img src="docs/gallery/table.png" width="760" alt="Check attendance">

The organizer can see that Kai hasn’t answered for Saturday and Emi hasn’t answered for Sunday. Scroll horizontally on a phone. Only the `voterId` row is editable. [`PollTheme.icons` and `colors`](example/lib/gallery.dart#L74) style everyone else’s responses.

```dart
Widget table() => GroupDatePoll(
  poll: poll, voterId: voter, onChanged: update,
  layout: PollLayout.table,
  labels: const PollLabels(unanswered: 'Open'),
  voteBuilder: (context, tally, vote, selected, toggle) => IconButton(
    tooltip: vote.name,
    isSelected: selected,
    onPressed: toggle,
    color: selected ? Colors.teal : Colors.grey,
    icon: Icon(const [Icons.check, Icons.help_outline, Icons.close][vote.index]),
  ),
);
```

### Change labels, colors or voting controls

| Listening party in dark mode | Pizza after work |
| --- | --- |
| <img src="docs/gallery/theme.png" width="350" alt="Listening party in dark mode"> | <img src="docs/gallery/buttons.png" width="350" alt="Pizza after work"> |
| Match a dark event screen with **In / Unsure / Out**. `PollLabels` changes copy and [`PollTheme`](example/lib/gallery.dart#L62) sets colors and icons. Stored values stay `yes / maybe / no`. | Use faces to respond quickly. [`reactionButton`](example/lib/gallery.dart#L143) styles the `selected` answer and passes `toggle` to `onPressed` to select or clear. Counts and cards stay built in. |

```dart
Widget listeningParty() => Theme(
  data: ThemeData.dark(),
  child: Material(child: GroupDatePoll(
    poll: poll, voterId: voter, onChanged: update,
    labels: const PollLabels(yes: 'In', maybe: 'Unsure', no: 'Out'),
    theme: const PollTheme(
      colors: {Vote.yes: Color(0xff9debc4), Vote.maybe: Color(0xffffd78e),
               Vote.no: Color(0xffffa5bd)},
      icons: {Vote.yes: Icons.done, Vote.maybe: Icons.schedule, Vote.no: Icons.close},
    ),
  )),
);

Widget pizza() => GroupDatePoll(
  poll: poll, voterId: voter, onChanged: update,
  voteBuilder: (context, tally, vote, selected, toggle) => ChoiceChip(
    avatar: Icon(const [Icons.sentiment_satisfied, Icons.sentiment_neutral,
                        Icons.sentiment_dissatisfied][vote.index]),
    label: Text(vote.name),
    selected: selected,
    showCheckmark: false,
    onSelected: (_) => toggle(),
  ),
);
```

### Share results or compare headcounts

| After voting closes | Reserve a table |
| --- | --- |
| <img src="docs/gallery/results.png" width="350" alt="After voting closes"> | <img src="docs/gallery/compact.png" width="350" alt="Reserve a table"> |
| Omit `voterId` and `onChanged` after loading results. Friday has four guests, but required guest Lia declined. Saturday wins with three. `poll.best` includes every tie. | Put date, time and headcount together. [`compactCard`](example/lib/gallery.dart#L167) reads `entry.tally.yes`, stars `entry.isBest` and keeps the usual buttons via `entry.controls`. |

```dart
Widget results() {
  final choices = poll.best.map((t) => t.slot.label);
  return Column(children: [
    Text(choices.isEmpty ? 'No match yet' : choices.join(' / ')),
    GroupDatePoll(poll: poll),
  ]);
}

Widget booking() => GroupDatePoll(
  poll: poll, voterId: voter, onChanged: update,
  cardBuilder: (context, entry) => Card(
    child: ListTile(
      leading: Icon(entry.isBest ? Icons.star : Icons.event),
      title: Text('${entry.tally.slot.label} · ${entry.tally.yes} going'),
      subtitle: entry.controls,
    ),
  ),
);
```

### Custom layouts and embedded polls

| Evening run | Vote in a chat |
| --- | --- |
| <img src="docs/gallery/timeline.png" width="350" alt="Evening run"> | <img src="docs/gallery/chat.png" width="350" alt="Vote in a chat"> |
| Put start times on the left and votes on the right. [`dinnerTimeline`](example/lib/timeline.dart) lays out entries in input order and uses `entry.controls` to place the buttons from `voteBuilder`. | Let guests tap every day they can attend inside a [chat bubble](example/lib/gallery.dart#L214). Update with the poll returned by `withVote`. Clearing sends `null` (unanswered). Use three choices if you need to capture declines and tentative plans. |

```dart
Widget runSchedule() => GroupDatePoll(
  poll: poll, voterId: voter, onChanged: update,
  builder: (context, entries) => Column(children: [
    for (final entry in entries)
      ListTile(
        leading: Icon(entry.isBest ? Icons.stars : Icons.schedule),
        title: Text(entry.tally.slot.label),
        subtitle: entry.controls,
      ),
  ]),
);

Widget chatOptions() => Column(children: [
  for (final t in poll.tallies)
    CheckboxListTile(
      title: Text('${t.slot.label} · ${t.yes}'),
      value: poll.ballots[voter]?[t.slot.id] == Vote.yes,
      onChanged: (checked) => update(
        poll.withVote(voter, t.slot.id, checked == true ? Vote.yes : null),
      ),
    ),
]);
```

### Fully custom swipeable tickets

<img src="docs/gallery/tickets.png" width="760" alt="See who is going each day">

Swipe to see who is going before picking a night. [`dinnerTickets`](example/lib/tickets.dart) draws the entire layout and buttons via `builder`. Read `entry.selected`, call `entry.onChanged?.call(Vote.yes)` to join or `entry.onChanged?.call(null)` to clear. Both `entry.controls` and `entry.onChanged` are `null` in read-only mode.

```dart
Widget tickets() => GroupDatePoll(
  poll: poll, voterId: voter, onChanged: update,
  builder: (context, entries) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(children: [
      for (final entry in entries)
        SizedBox(width: 270, child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Text(entry.tally.slot.label),
              Text('${entry.tally.yes} going'),
              if (entry.isBest) const Icon(Icons.star),
              if (entry.onChanged != null)
                Wrap(children: [
                  for (final vote in Vote.values)
                    ChoiceChip(
                      label: Text(vote.name),
                      selected: entry.selected == vote,
                      onSelected: (on) => entry.onChanged!(on ? vote : null),
                    ),
                ]),
            ]),
          ),
        )),
    ]),
  ),
);
```

### Run the gallery

From the repository root, start the sample and switch between all eleven views using the menu at the top. The gallery and HTML demo reset on page reload.

```sh
cd example
flutter pub get
flutter run -d chrome -t lib/gallery.dart
```

In the [web demo](https://takumi-dev.github.io/group-date-poll/), switch between **Table**, **Cards**, **Calendar**, **Timeline** and **Full custom**. Change Lia’s Friday vote to Yes and watch the recommendation move from Saturday to Friday. Use **Phone preview** on desktop to check a 375 px layout, then **Copy code** to get a Flutter app with your settings.

The [offline HTML demo](docs/index.html) runs locally. Its table lets you try every guest’s votes. Set `voterId` to the signed-in guest’s ID in your Flutter app.

[Customization & API](docs/API.md) · [Generated example](example/lib/playground.dart) · [Benchmark](docs/API.md#reproduce-the-microbenchmark)

## Labels and ranking rules

For a results view, pass only `poll`. Supply `PollLabels` to localize the controls.

| Guest response | Required guest | Other guest |
| --- | --- | --- |
| Yes | Confirms attendance | Adds a confirmation |
| Maybe | Keeps the date pending | Breaks ties on confirmations |
| No | Blocks the date | Counts as unavailable |
| No response | Keeps the date pending | Counted separately |

A candidate needs at least one Yes and every required guest’s confirmation. Among eligible dates, Yes count wins, followed by Maybe count. `best` can be empty or contain multiple dates. `ranked` preserves the original order of exact ties. `tallies` always follows input order so the controls stay put while someone votes.

## Restore saved votes and check availability

Here a required guest voted maybe. `pending` lists required guests with tentative or missing votes, and `vetoes` lists required guests who declined. Switch `Vote.maybe` to `Vote.yes` to make the slot `ready` and include it in `best`. Tied winners are retained.

Save the new poll returned by `withVote` and reuse the same guest and slot IDs when restoring it.

To try the calculation alone, save this as `example.dart` in the app and run `dart run example.dart`.

```dart
import 'dart:convert';
import 'package:group_date_poll/poll.dart';

void main() {
  const guests = [Guest('a', 'A', essential: true)];
  const slots = [PollSlot('fri', 'Friday')];
  final poll = DatePoll(guests: guests, slots: slots)
      .withVote('a', 'fri', Vote.maybe);
  final json = jsonEncode(poll.toNames());
  final restored = DatePoll(
    guests: guests,
    slots: slots,
    ballots: DatePoll.parseVotes(jsonDecode(json) as Map<String, dynamic>),
  );
  final tally = restored.tallies.single;
  print([tally.pending.length, tally.ready].join(' ')); // => 1 false
}
```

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

To refresh the README screenshots, set `FLUTTER_ROOT` to the active Flutter SDK directory and run the following command. Ordinary tests leave the images untouched.

```sh
flutter test test/gallery_test.dart --dart-define=GALLERY_FONTS="$FLUTTER_ROOT/bin/cache/artifacts/material_fonts"
```

[Contribution guide](CONTRIBUTING.md) · [Starter issues](https://github.com/takumi-dev/group-date-poll/issues?q=is%3Aopen+label%3A%22good+first+issue%22) · [License](LICENSE)
