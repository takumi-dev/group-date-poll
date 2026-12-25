# Group Date Poll 日本語ガイド

Flutterアプリに日程調整の投票欄を追加できます。参加できる人数と、必須参加者の回答をもとに候補日を並べます。

[1ファイルで試す](#導入) ・ [UI別の使用例](#ui別の使用例) ・ [English](README.md) ・ [デモを試す](https://takumi-dev.github.io/group-date-poll/?lang=ja) ・ [サンプル](example/) ・ [MITライセンス](LICENSE)

## 招待状で回答を保存し、次に開いたときに表示する

食事会に招待された Lia が、金曜は **No**、土曜は **Yes**、日曜は **Maybe** と回答する例です。必須参加者の Lia が参加できる土曜19時がおすすめになります。

| ① 3日分を選択 | ② 保存して結果を確認 | ③ 再読み込みして編集 |
| --- | --- | --- |
| <img src="docs/gallery/vote.png" width="300" alt="3件の回答を選び、保存できる状態"> | <img src="docs/gallery/saved.png" width="300" alt="土曜19時を推奨。日別の集計と編集ボタン"> | <img src="docs/gallery/restored.png" width="300" alt="保存した3件が選択済みの投票フォーム"> |

リポジトリ直下から起動します。**Save votes** を押してから同じタブを再読み込みしてください。前回の選択が残っています。金曜を **Yes** に変えて再保存すると、参加できる人数が5人になり、おすすめが金曜18時に変わります。

```sh
cd example
flutter pub get
flutter run -d chrome --web-port=8765 -t lib/vote.dart
```

**集計だけを見るには**、保存したタブの URL の末尾を `/?view=results` にします（例 `http://localhost:8765/?view=results`）。同じ保存先から読み込み、投票ボタンのない画面を表示します。クエリを外すと再び編集できます。

<details>
<summary>保存した回答を読み込んだ閲覧専用画面</summary>

<img src="docs/gallery/loaded-results.png" width="350" alt="金曜は必須参加者が欠席、土曜が最適、日曜は未定の集計画面">

</details>

招待状アプリは `shared_preferences` を使って Lia の回答を端末に保存します。Web では同じブラウザプロファイル・ホスト・ポートを使ってください。ほかの5人はサンプルデータで、端末間の同期はありません。

[保存と読み込み](example/lib/vote.dart) · [投票フォーム](example/lib/vote_form.dart) · [JSONの変換](example/lib/ballot.dart) · [UI別の使用例](#ui別の使用例) · [導入手順](#導入)

## 導入

### まずは1ファイルで投票から保存まで試す

次は、上の招待状を **Lia と Sam の2人、標準のカード、保存ボタン** に絞った例です。画像やサンプル専用の Dart ファイルは不要です。画面が持つ `poll` が下書きで、投票欄・集計・保存処理が同じデータを使います。

| いつ | アプリの処理 | 画面の変化 |
| --- | --- | --- |
| 開いたとき | `load()` が Sam の回答と保存済みの Lia の回答から `DatePoll` を作る | 初回は Lia の欄が未回答、次回は保存した選択を表示 |
| 候補を押したとき | `GroupDatePoll` → `onChanged` → `update(next)` → `setState` | 選択とおすすめをすぐ更新。端末の保存内容はそのまま |
| **Save** を押したとき | `save()` が Lia の回答だけを JSON にして端末に書き込む | 成功すると **Saved** を表示。失敗したら下書きを残して再試行 |
| 集計ページを開いたとき | 同じ `load()` を通り、`GroupDatePoll(poll: poll)` に渡す | 保存済みの集計だけを表示 |

**1. 依存関係を追加する**　Flutter 3.24 以上、Dart 3.5 以上を使います。アプリとこのリポジトリを同じフォルダに並べ、アプリの `pubspec.yaml` の `dependencies` に追加します。`shared_preferences` はこの例の端末保存に使います。保存先を自前で用意する場合は不要です。

```yaml
dependencies:
  group_date_poll:
    path: ../group-date-poll
  shared_preferences: ^2.5.3
```

<details>
<summary>Git から公開版を導入する場合</summary>

公開版を使う場合は次の指定もできます。このページのビルダーを試すには上の `path` を使ってください。

```yaml
  group_date_poll:
    git:
      url: https://github.com/takumi-dev/group-date-poll.git
      ref: v0.1.0
```

</details>

**2. アプリの `lib/main.dart` に貼り付ける**　下のコードはそのまま実行できます。自分のアプリでは `voter` をログイン中の参加者 ID に、`load()` 内の参加者・候補・Sam の回答を取得したデータに置き換えてください。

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

  late Future<void> ready = load(); // 読み込みは画面を開いたときに一度だけ。
  late DatePoll poll;
  bool saving = false;

  // ① 最新の参加者と候補日に、本人の保存済み回答を重ねる。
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

  // ② タップのたびに、画面が持つ下書きを入れ替える。
  void update(DatePoll next) => setState(() => poll = next);

  Widget cards() => GroupDatePoll(
    poll: poll, voterId: voter, onChanged: update,
  );

  // ③ 保存ボタンを押したときだけ、本人の回答を書き込む。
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

  // ④ 読み込み後に、集計だけを表示するか投票を受け付けるかを選ぶ。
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
            AbsorbPointer(absorbing: saving, child: cards()), // UIの差し替え箇所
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

**3. 保存と復元を確認する**　アプリのルートで実行します。

```sh
flutter pub get
flutter run -d chrome --web-port=8766
```

- 金曜 **No**、土曜 **Yes**、日曜 **Maybe** を選ぶと、土曜が **Best** になります。**Save** を押します。
- 金曜を **Yes** にすると、Sam も参加できる金曜が **Best** になります。今度は保存せずに再読み込みします。金曜は保存済みの **No** に戻ります。
- 同じブラウザで `/?view=results` を開くと、土曜が **Best** の集計を確認できます。投票画面の URL に戻ると再編集できます。

スマホアプリでは `readOnly` に画面の引数や編集権限に応じた値を渡します。閲覧用の画面を試すには `final readOnly = true;` とします。

### 実際の招待状ではどこに書くか

上の1ファイル版は途中までの回答も保存できます。冒頭の招待状は、全候補に答えると保存できます。役割を次のように分けています。

| 1ファイル版 | 招待状の実装 | 担当すること |
| --- | --- | --- |
| `load()` の初期データ | [dinner.dart](example/lib/dinner.dart) と [`invitation()`](example/lib/vote_form.dart) | 6人・3日分のデータを用意し、Lia の行だけを空にする |
| `cards()` と `update()` | [vote_form.dart](example/lib/vote_form.dart) | `builder` で候補を描き、`onChanged` から下書きを更新。保存時に `await widget.onSubmit(_draft)` を呼ぶ |
| `build()`、`load()`、`save()` | [vote.dart](example/lib/vote.dart) | 読み込み、失敗時の再試行、編集と閲覧の切り替え、端末への書き込み |
| JSON の変換 | [ballot.dart](example/lib/ballot.dart) | `encodeBallot` で本人の行を保存し、`restoreBallot` で最新の投票データに重ねる |

**保存される内容**　初回に選んだ3件は次の JSON になります。参加者名や日付ラベルは保存しません。復元時も同じ参加者 ID と候補 ID を使い、保存キーはイベント・参加者・保存形式ごとに分けます。

```json
{"Lia":{"fri":"no","sat":"yes","sun":"maybe"}}
```

**複数人で共有する場合**は、アプリ側で認証と通信を実装します。一括保存なら `onSubmit` で本人の行だけを送信し、最新の集計を再取得します。タップごとに保存する場合は [`onVoteChanged`](docs/API.md#replace-just-the-vote-buttons) の `guestId`、`slotId`、`vote` だけを送ります。`null` はその回答の削除です。

## UI別の使用例

標準の投票欄を使う場合は `layout`、ボタンだけなら `voteBuilder`、候補1件の見た目なら `cardBuilder`、画面全体なら `builder` を使います。既存のチャットに合わせる場合は集計用の `DatePoll` だけでも使えます。

[11画面を起動する](#手元で試す) · [フルカスタムのデモ](https://takumi-dev.github.io/group-date-poll/?lang=ja&layout=custom) · [スマホ表示](docs/phone-preview.png)

### 表示だけを差し替える手順

[1ファイル版](#導入)の `_PollPageState` に、使いたいメソッドを `cards()` と並べて追加します。例えばカレンダーなら `calendar()` を追加して、`build()` の **`child: cards()` を `child: calendar()` に変更**します。`poll` と `update` を共用するので、読み込みと保存のコードはそのままです。

| 作りたい画面 | 呼び出すメソッド | 変更する部分 |
| --- | --- | --- |
| 標準カード・カレンダー・回答表 | [`cards()`](#導入) / [`calendar()`](#標準のカードとカレンダー) / [`table()`](#回答表で未回答の人を探す) | `layout` |
| 配色や文言・投票ボタン | [`listeningParty()`](#テーマとボタンを変える) / [`pizza()`](#テーマとボタンを変える) | `theme` と `labels` / `voteBuilder` |
| 人数を強調した候補 | [`booking()`](#集計の共有と予約人数の比較) | `cardBuilder` |
| タイムライン・参加チケット | [`runSchedule()`](#独自のレイアウトと既存画面への埋め込み) / [`tickets()`](#フルカスタムの参加チケット) | `builder` |
| チャットで複数選択 | [`chatOptions()`](#独自のレイアウトと既存画面への埋め込み) | `DatePoll.withVote` |
| 閲覧専用の結果 | [`results()`](#集計の共有と予約人数の比較) | `if (readOnly)` の直下の `GroupDatePoll(poll: poll)` を置き換える |

以下は、各画面の投票や集計の仕組みを示す簡略版です。スクリーンショットは6人のギャラリーで撮影したため、2人の例と人数や装飾が異なります。

<details>
<summary>見出しやイラストも含めて画像と同じ画面を動かす</summary>

[ギャラリーを起動](#手元で試す)すると、画面上部のメニューで切り替えられます。実装は [gallery.dart](example/lib/gallery.dart) の `galleryPanel` が画面全体、`galleryPoll` が投票部分、[gallery_style.dart](example/lib/gallery_style.dart) がテーマとアバターを担当します。

</details>

### 標準のカードとカレンダー

| 友人との食事会 | ピクニックの日付選び |
| --- | --- |
| <img src="docs/gallery/cards.png" width="350" alt="友人との食事会"> | <img src="docs/gallery/calendar.png" width="350" alt="ピクニックの日付選び"> |
| 各日の参加人数を見ながら回答します。金曜の **No** を **Yes** にすると、おすすめが土曜から金曜に移ります。標準カードは1ファイル版の `cards()` で表示できます。 | 9日をタップすると土曜の候補だけが開きます。各 `PollSlot` に利用者の現地日付を `date: DateTime(2027, 1, 9)` のように設定します。同日の複数の時間帯もまとめて表示できます。 |

```dart
Widget calendar() => GroupDatePoll(
  poll: poll, voterId: voter, onChanged: update,
  layout: PollLayout.calendar,
);
```

### 回答表で未回答の人を探す

<img src="docs/gallery/table.png" width="760" alt="幹事の出欠確認">

幹事は土曜の Kai と日曜の Emi が未回答だと分かります。スマホでは表を横にスクロールできます。編集できるのは `voterId` の行だけです。画像の色付きの回答は [`PollTheme.icons` と `colors`](example/lib/gallery.dart#L74) で指定しています。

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

### テーマとボタンを変える

| 音楽イベントのダークテーマ | 仕事帰りのピザに誘う |
| --- | --- |
| <img src="docs/gallery/theme.png" width="350" alt="音楽イベントのダークテーマ"> | <img src="docs/gallery/buttons.png" width="350" alt="仕事帰りのピザに誘う"> |
| アプリのダークテーマに合わせて回答を **In / Unsure / Out** に変更します。`PollLabels` は表示文言、[`PollTheme`](example/lib/gallery.dart#L62) は選択色とアイコンを指定します。保存する値は `yes / maybe / no` のままです。 | 表情付きのボタンで気軽に回答します。[`reactionButton`](example/lib/gallery.dart#L143) は `selected` で色を変え、`onPressed: toggle` で選択と取り消しを処理します。集計やカードは標準のままです。 |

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

### 集計の共有と予約人数の比較

| 締切後の結果を共有 | レストラン予約前の確認 |
| --- | --- |
| <img src="docs/gallery/results.png" width="350" alt="締切後の結果を共有"> | <img src="docs/gallery/compact.png" width="350" alt="レストラン予約前の確認"> |
| 集計を読み込んだら `voterId` と `onChanged` を省きます。金曜は参加4人でも必須の Lia が欠席なので、3人が参加できる土曜を推奨します。`poll.best` は同率の候補をすべて返します。 | 日付・時刻・参加人数を小さくまとめます。[`compactCard`](example/lib/gallery.dart#L167) が `entry.tally.yes` を人数、`entry.isBest` を星で表示し、`entry.controls` に標準の投票欄を残します。 |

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

### 独自のレイアウトと既存画面への埋め込み

| ランニングの集合時刻 | チャットで行ける日を選ぶ |
| --- | --- |
| <img src="docs/gallery/timeline.png" width="350" alt="ランニングの集合時刻"> | <img src="docs/gallery/chat.png" width="350" alt="チャットで行ける日を選ぶ"> |
| 時刻を左、集計と操作を右に並べます。[`dinnerTimeline`](example/lib/timeline.dart) は `builder` が受け取る候補を入力順に並べ、`entry.controls` に `voteBuilder` で作ったボタンを配置します。 | [会話の吹き出し](example/lib/gallery.dart#L214)に参加できる日を複数選ぶボタンを置きます。`DatePoll` だけを使い、`withVote` の戻り値で更新します。選択解除は `null`（未回答）です。欠席と未定の区別が必要なら3択を使います。 |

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

### フルカスタムの参加チケット

<img src="docs/gallery/tickets.png" width="760" alt="日ごとの参加者を確認">

横にスワイプして、参加予定の顔ぶれを見ながら回答します。[`dinnerTickets`](example/lib/tickets.dart) は `builder` で候補の配置もボタンも描きます。`entry.selected` が現在の回答です。独自ボタンから `entry.onChanged?.call(Vote.yes)` で参加、`entry.onChanged?.call(null)` で取り消します。閲覧専用では `entry.controls` と `entry.onChanged` が両方 `null` になります。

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

### 手元で試す

リポジトリ直下から次のコマンドで起動します。画面上部のメニューで11種類を切り替えられます。ギャラリーと HTML デモの回答はページを再読み込みすると初期状態に戻ります。

```sh
cd example
flutter pub get
flutter run -d chrome -t lib/gallery.dart
```

[ブラウザのデモ](https://takumi-dev.github.io/group-date-poll/?lang=ja)では表・カード・カレンダー・タイムライン・フルカスタムを切り替えられます。Lia の金曜の回答を「参加」にすると、おすすめが土曜から金曜に変わります。PC では「スマホ表示」で幅375pxを確認し、「コードをコピー」で設定を反映した `main.dart` を取得できます。

[オフライン版](docs/index.html)も使えます。デモは HTML によるプレビューで、表では全員の回答を試せます。Flutter では `voterId` をログイン中の参加者の ID に合わせてください。

- `DatePoll(ranking: (a, b) => a.no.compareTo(b.no), ...)` で同じ参加条件の中で欠席の少ない日を優先します。同率は0を返します。参加条件そのものを変える場合は `tallies` を使います。
- `onChanged` が画面用の新しい状態を、`onVoteChanged` が参加者ID・候補ID・新しい回答を返します。取り消したときは回答が `null` です。

[APIと実測値](docs/API.md) ・ [生成コードの例](example/lib/playground.dart)

## 日本語表示と集計ルール

投票欄を日本語にする場合は、`cards()` の `GroupDatePoll` に `labels` を追加します。

```dart
labels: const PollLabels(
  yes: '参加', maybe: '未定', no: '欠席', best: 'おすすめ',
  waiting: '確認中', blocked: '参加不可', unanswered: '未回答',
  clear: '同じ回答をもう一度押すと取り消せます',
),
```

`poll` だけを渡すと閲覧専用です。必須参加者が全員参加でき、かつ参加者が1人以上いる日を比較します。参加数、未定数の順に並べ、同率は入力順で保持します。`best` が空の場合や複数ある場合も扱ってください。

`PollLabels` で表示文言を変更できます。`ranked` は同順位の候補を入力順に保ち、`tallies` は常に入力順なので投票中に列が動きません。

| 回答 | 必須参加者 | その他の参加者 |
|---|---|---|
| 参加 | 参加を確定 | 参加人数に加算 |
| 未定 | 日程の確定を保留 | 参加人数が同じ場合の比較に使用 |
| 欠席 | 候補から除外 | 欠席人数に加算 |
| 未回答 | 日程の確定を保留 | 未回答として集計 |

## 保存した回答を読み込んで集計する

下の例では必須参加者が「未定」と回答しています。`pending` は必須参加者のうち未回答または未定の人、`vetoes` は欠席の人です。`Vote.maybe` を `Vote.yes` に変えると `ready` が真になり、この日が `best` に入ります。同率の候補はすべて返ります。

`withVote` は変更後の投票データを返します。保存するときは戻り値を使い、復元するときは同じ参加者IDと候補IDを用意します。

計算だけを試す場合は、次の例をアプリの `example.dart` に保存し、`dart run example.dart` を実行します。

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

## サンプルの実行

```sh
git clone https://github.com/takumi-dev/group-date-poll.git
cd group-date-poll/example
flutter pub get
flutter run -d chrome
```

## テストとデモの再生成

リポジトリ直下で実行します。デモの変更は `tool/demo.html` または `tool/playground.dart` に加え、下記の手順で `docs/index.html` を再生成します。

```sh
flutter pub get
dart analyze --fatal-infos
flutter test
dart tool/build_demo.dart
```

README のスクリーンショットを更新するときは、使用中の Flutter SDK のルートを `FLUTTER_ROOT` に設定して次を実行します。通常のテストでは画像は変わりません。

```sh
flutter test test/gallery_test.dart --dart-define=GALLERY_FONTS="$FLUTTER_ROOT/bin/cache/artifacts/material_fonts"
```

[貢献ガイド](CONTRIBUTING.md) ・ [課題一覧](https://github.com/takumi-dev/group-date-poll/issues)
