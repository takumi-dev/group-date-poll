# Group Date Poll 日本語ガイド

[English](README.md) ・ [デモを試す](https://takumi-dev.github.io/group-date-poll/) ・ [サンプル](example/) ・ [MITライセンス](LICENSE)

Flutterアプリに日程投票を組み込めます。必須参加者の返事を考慮し、同率の候補をすべて表示します。

Lia の金曜日の回答を2回クリックします。1回目で未回答、2回目で参加となり、おすすめが土曜日から金曜日に変わります。 [デモのHTMLファイル](docs/index.html)をダウンロードしてブラウザで開くと、オフラインでも試せます。

<img src="docs/widget.png" width="320" alt="Flutter poll with a pending Saturday and a confirmed Sunday">

## カスタマイズ

デモで投票と必須参加者を変更し、Flutter layout を選ぶと「Copy code」でその状態の main.dart をコピーできます。プレビューは全員の投票表で、生成したアプリは Lia の回答を編集します。実際のアプリでは `voterId` をログイン中の参加者に合わせてください。

- `PollLayout.cards` が標準です。`table` で一覧、`calendar` で月別表示になります。カレンダーでは全候補の `PollSlot.date` に表示先の現地日付を設定します。
- `PollTheme` で各回答の色やアイコン、カード余白を設定できます。`voteBuilder` を使えば、選択と取り消しの処理を残してボタンだけ変更できます。
- `DatePoll(ranking: (a, b) => a.no.compareTo(b.no), ...)` で同じ参加条件の中で欠席の少ない日を優先します。同率は0を返します。参加条件そのものを変える場合は `tallies` を使います。
- `onChanged` が画面用の新しい状態を、`onVoteChanged` が参加者ID・候補ID・新しい回答を返します。取り消したときは回答が `null` です。

[APIと実測値](docs/API.md) ・ [生成コードの例](example/lib/playground.dart)

## 導入

Flutter 3.24以上、Dart 3.5以上を使います。`pubspec.yaml` に追加して `flutter pub get` を実行します。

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

## 使い方

`poll` を画面の状態として保持し、スクロール可能な親の中に次のように置きます。

```dart
GroupDatePoll(
  poll: poll,
  voterId: 'sam',
  onChanged: (next) => setState(() => poll = next),
  labels: const PollLabels(yes: '参加', maybe: '未定', no: '欠席',
      best: 'おすすめ', waiting: '確認中', blocked: '参加不可',
      unanswered: '未回答', clear: '同じ項目をもう一度押すと取り消せます'),
)
```

`poll` だけを渡すと閲覧専用です。必須参加者が全員参加でき、かつ参加者が1人以上いる日を比較します。参加数、未定数の順に並べ、同率は入力順で保持します。`best` が空の場合や複数ある場合も扱ってください。

日付の表示、タイムゾーン、参加者の認証、保存、同時更新の処理はアプリ側で行います。回答は `toNames()` と `DatePoll.parseVotes` で復元できます。候補と参加者の定義は別に保存します。デモはDartの集計処理にHTMLの投票表を組み合わせています。

## サンプルの実行

```sh
git clone https://github.com/takumi-dev/group-date-poll.git
cd group-date-poll/example
flutter pub get
flutter run -d chrome
```

## テストとデモの再生成

リポジトリのルートで実行します。

```sh
flutter pub get
dart analyze --fatal-infos
flutter test
dart tool/build_demo.dart
```

[貢献ガイド](CONTRIBUTING.md) ・ [課題一覧](https://github.com/takumi-dev/group-date-poll/issues)
