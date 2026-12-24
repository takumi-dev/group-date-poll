# Contributing to Group Date Poll

Start with [an open issue](https://github.com/takumi-dev/group-date-poll/issues) or share a small example that shows a problem. English and Japanese reports are welcome. Use synthetic data and remove any identifying details.

## Run locally

```sh
flutter pub get
dart analyze --fatal-infos
flutter test
dart tool/build_demo.dart
```

Use the example project for widget changes. Check compact widths, larger text and both stable and minimum supported Flutter when possible. Keep the model independent of Flutter.

## Before opening a pull request

- Keep changes focused and include a regression test when fixing a bug.
- Update both guides when the public API changes. Contributions in either language are welcome and we can help translate.
- Change the demo source in `tool/` and rebuild it. Include a screenshot for visible changes.
- Explain the behavior you verified and any limitations. Please use the existing MIT license.
