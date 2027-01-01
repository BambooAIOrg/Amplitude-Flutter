# SelfHostedAmplitude replaces this field by name.
-keepclassmembers class com.amplitude.core.Amplitude {
    kotlin.Lazy remoteConfigClient$delegate;
}
