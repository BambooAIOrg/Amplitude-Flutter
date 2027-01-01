package com.amplitude.amplitude_flutter

import com.amplitude.android.ConfigurationBuilder
import com.amplitude.core.RestrictedAmplitudeFeature
import org.junit.Assert.assertSame
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(manifest = Config.NONE, sdk = [28])
class SelfHostedAmplitudeTest {
    @OptIn(RestrictedAmplitudeFeature::class)
    @Test
    fun `remote config client is replaced before the SDK uses it`() {
        val configuration = ConfigurationBuilder("test", RuntimeEnvironment.getApplication())
            .apply {
                serverUrl = "http://127.0.0.1:1/2/httpapi"
                enableAutocaptureRemoteConfig = false
                enableDiagnostics = false
                autocapture = emptySet()
            }
            .build()

        val amplitude = SelfHostedAmplitude(configuration)

        assertSame(NoOpRemoteConfigClient, amplitude.remoteConfigClient)
        val diagnostics = amplitude.diagnosticsClient
        val used = diagnostics.javaClass.getDeclaredField("remoteConfigClient")
            .apply { isAccessible = true }
            .get(diagnostics)
        assertSame(NoOpRemoteConfigClient, used)
    }
}
