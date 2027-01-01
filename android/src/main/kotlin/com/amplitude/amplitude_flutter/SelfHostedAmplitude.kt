package com.amplitude.amplitude_flutter

import com.amplitude.android.Amplitude
import com.amplitude.android.Configuration
import com.amplitude.core.RestrictedAmplitudeFeature
import com.amplitude.core.remoteconfig.RemoteConfigClient
import kotlinx.coroutines.Deferred

/**
 * Amplitude client that never contacts Amplitude's remote-config service.
 *
 * `enableDiagnostics = false` is not enough: the SDK's diagnostics client still
 * subscribes to remote config when it is created, which sends a request to
 * sr-client-cfg.amplitude.com and lets the response turn diagnostics back on.
 * The SDK has no option for this, so the client is replaced by reflection.
 *
 * Checked against analytics-android 1.29.1. Re-check when bumping the SDK; the
 * field name is also kept in consumer-rules.pro.
 */
internal class SelfHostedAmplitude(configuration: Configuration) : Amplitude(configuration) {
    /**
     * Called by the super constructor after its fields are set and before anything
     * reads the remote-config client. Do not use properties of this class here:
     * they are not initialized yet.
     *
     * Throws if the field is missing, so an incompatible SDK fails to initialize
     * instead of silently sending the request again.
     */
    override fun build(): Deferred<Boolean> {
        com.amplitude.core.Amplitude::class.java
            .getDeclaredField("remoteConfigClient\$delegate")
            .apply { isAccessible = true }
            .set(this, lazyOf(NoOpRemoteConfigClient))
        return super.build()
    }
}

@OptIn(RestrictedAmplitudeFeature::class)
internal object NoOpRemoteConfigClient : RemoteConfigClient {
    override fun subscribe(
        key: RemoteConfigClient.Key,
        deliveryMode: RemoteConfigClient.DeliveryMode,
        callback: RemoteConfigClient.RemoteConfigCallback,
    ) = Unit

    override fun updateConfigs() = Unit
}
