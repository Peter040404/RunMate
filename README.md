# RunMate
**Flutter · Dart · Android · Firebase** | [Peter Leong Weng Sing](https://github.com/Peter040404) · Final year project, UTAR

RunMate turns a GPS track and phone sensor readings into live pace and cadence feedback. After a run, it compares the session with training goals, recent activity and recovery check-ins. A runner can review the route, follow an interval session or export a run as CSV.

## Review the code

| Question | Implementation | Test |
| --- | --- | --- |
| How do noisy samples become steps? | [Smoothing and minimum step interval](lib/algorithms/step_detection_algorithm.dart) | [Detection tests](test/step_detection_algorithm_test.dart) |
| How is live pace kept stable? | [Rolling time window](lib/algorithms/rolling_pace_estimator.dart) | [Pace tests](test/rolling_pace_estimator_test.dart) |
| How does feedback adapt? | [Recommendation rules](lib/algorithms/rule_based_recommendation_engine.dart) | [Recommendation tests](test/rule_based_recommendation_engine_test.dart) |
| What changes the next training plan? | [Adaptive plan generator](lib/algorithms/adaptive_training_plan_generator.dart) | [Plan tests](test/adaptive_training_plan_generator_test.dart) |

[Run screen](lib/screens/run_screen.dart) → [Session analysis](lib/services/run_analysis_service.dart) → [Summary](lib/screens/summary_screen.dart)

The recommendation engine runs locally. Optional [callable functions](functions/index.js) support coach chat and place search. See the [design notes](docs/PERSONALISATION_AND_VALIDATION.md) for assumptions and limitations.

## Run the tests

Use Flutter with Dart 3.10.8 or a compatible later 3.x SDK. From the repository root run

```sh
flutter pub get
flutter test
```

No personal Firebase project is needed for the unit and widget tests.

## Android setup

1. Install the Flutter Android toolchain and Java 17. Flutter supplies missing Gradle wrapper files during the first Android build.
2. Register `com.runmate.app` in a Firebase project you control. Place its `google-services.json` in `android/app/`. Enable email/password authentication and create a Firestore database. Review [the rules](firestore.rules) before applying them in a test project.
3. Run `flutter run` on a connected Android device. Grant location and motion permissions for live tracking. Use a physical device for sensor checks.
4. For optional cloud features, install the dependencies with `npm ci` in `functions/`. Configure `OPENAI_API_KEY` and `GOOGLE_PLACES_API_KEY` as Firebase Functions secrets in your own environment before deploying. External providers may charge for usage. Avoid sending private running data to third-party services.

This public edition uses the FYP2 source with Android-native Firebase configuration and a replacement launcher icon. Personal project identifiers, local paths, generated dependencies, credentials and activity records are excluded.
