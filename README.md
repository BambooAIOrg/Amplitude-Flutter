# Bamboo self-hosted Amplitude Flutter SDK

This is BambooAIOrg's privacy-focused fork of Amplitude Flutter 4.7.1. It keeps
the mature local queue, batching, retry, crash recovery, and identity APIs while
sending analytics events only to a required self-hosted endpoint.

## Installation and quick start

Use the fork directly from GitHub and pin the commit or release used by your app.
Apple builds must use Flutter Swift Package Manager; CocoaPods is intentionally
rejected because it would resolve the unpatched upstream Swift binaries.

```yaml
dependencies:
  amplitude_flutter:
    git:
      url: https://github.com/BambooAIOrg/Amplitude-Flutter.git
      ref: 4.7.1-bamboo.1
```

```dart
final analytics = Amplitude(Configuration(
  apiKey: 'bamboo-self-hosted',
  serverUrl: 'https://analytics.example.com/2/httpapi',
));
```

`serverUrl` is mandatory. Android diagnostics and remote configuration are
disabled in the native configuration, and web remote configuration is forced
off. Apple uses pinned Bamboo forks of
Amplitude-Swift and AmplitudeCore-Swift, where the initial remote-config request
is also disabled.

The fork snapshots identity at event creation. For ordinary identified events,
`user_id` and `device_id` are written directly onto the event. After an identity
mutation, the reserved `_bamboo_identity` event property records the event-time
state and revision; self-hosted ingestion should treat it as authoritative,
especially when `state` is `anonymous` after `reset()`.

## Compatibility

From Amplitude Flutter v4, we bump up the kotlin version to v1.9.22 to support latest Gradle.

The following matrix lists the minimum support for Amplitude Flutter SDK version.

| Amplitude Flutter |  Dart   | Flutter | Gradle | Android Gradle Plugin | Kotlin Gradle Plugin |
|-------------------|---------|---------|--------|-----------------------|-----------------------|
| >= 4.0.0          | >=3.3   | >=3.7   | 8.2    | 8.2.2                 | 1.9.22                |


Learn more about the Android [Gradle Plugin compatibility](https://developer.android.com/studio/releases/gradle-plugin#updating-gradle), [Gradle compatibility](https://docs.gradle.org/current/userguide/compatibility.html#kotlin), and [Kotlin compatibility](https://kotlinlang.org/docs/whatsnew17.html#bumping-minimum-supported-versions).

## Need Help?

If you have any problems or issues over our SDK, feel free to create a github issue or submit a request on [Amplitude Help](https://help.amplitude.com/hc/en-us/requests/new).
