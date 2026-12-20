package rs.terenzo.terenzo_location

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/**
 * Čita trenutnu lokaciju kroz `LocationManager`, bez biblioteka sa pub.dev ili Google Play servisa.
 * Veza sa Dartom je `LocationHostApi` (generisano iz `pigeons/location_api.dart`).
 *
 * Ishodi: lokacija, `denied` (korisnik nije dao dozvolu) i `unavailable` (dozvola postoji, ali
 * lokacije nema: servisi su isključeni, vreme je isteklo ili nema aktivnosti za dijalog dozvole).
 */
class TerenzoLocationPlugin :
    FlutterPlugin,
    ActivityAware,
    PluginRegistry.RequestPermissionsResultListener,
    LocationHostApi {
    private var context: Context? = null
    private var activity: ActivityPluginBinding? = null
    private val main = Handler(Looper.getMainLooper())

    // Pozivi koji čekaju odgovor korisnika na dijalog dozvole; dijalog je uvek samo jedan.
    private val waitingForPermission = mutableListOf<(Result<NativeLocation>) -> Unit>()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        LocationHostApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        LocationHostApi.setUp(binding.binaryMessenger, null)
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    // Okretanje ekrana: dijalog dozvole ostaje otvoren, pa pozivi koji čekaju ostaju.
    override fun onDetachedFromActivityForConfigChanges() {
        activity?.removeRequestPermissionsResultListener(this)
        activity = null
    }

    override fun onDetachedFromActivity() {
        onDetachedFromActivityForConfigChanges()
        answerAll(unavailable())
    }

    // Pigeon poziva ovu funkciju na glavnoj niti; nativni tok ispod radi sa povratnim pozivima.
    override suspend fun currentLocation(): NativeLocation =
        suspendCancellableCoroutine { continuation ->
            locate { result -> if (continuation.isActive) continuation.resume(result.getOrThrow()) }
        }

    private fun locate(callback: (Result<NativeLocation>) -> Unit) {
        val context = context
        if (context == null) {
            callback(Result.success(unavailable()))
            return
        }
        if (hasLocationPermission(context)) {
            read(context, callback)
            return
        }
        val binding = activity
        if (binding == null) {
            // Nema ekrana na kome bi se prikazao dijalog dozvole.
            callback(Result.success(unavailable()))
            return
        }
        if (askedBefore(context) &&
            !binding.activity.shouldShowRequestPermissionRationale(Manifest.permission.ACCESS_FINE_LOCATION) &&
            !binding.activity.shouldShowRequestPermissionRationale(Manifest.permission.ACCESS_COARSE_LOCATION)
        ) {
            // „Ne pitaj ponovo“: sistem više ne prikazuje dijalog, pa korisnika vodimo u podešavanja aplikacije,
            // gde dozvolu može da uključi. Pri sledećem traženju lokacije čita se normalno.
            openAppSettings(binding.activity)
            callback(Result.success(denied()))
            return
        }
        waitingForPermission.add(callback)
        if (waitingForPermission.size == 1) {
            markAsked(context)
            binding.activity.requestPermissions(
                arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION),
                PERMISSION_REQUEST,
            )
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != PERMISSION_REQUEST) return false
        val context = context
        val granted = grantResults.any { it == PackageManager.PERMISSION_GRANTED }
        val callbacks = waitingForPermission.toList()
        waitingForPermission.clear()
        for (callback in callbacks) {
            when {
                context == null -> callback(Result.success(unavailable()))
                granted -> read(context, callback)
                else -> callback(Result.success(denied()))
            }
        }
        return true
    }

    private fun askedBefore(context: Context) =
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE).getBoolean(ASKED, false)

    private fun markAsked(context: Context) =
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE).edit().putBoolean(ASKED, true).apply()

    private fun openAppSettings(activity: Activity) {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", activity.packageName, null))
        try {
            activity.startActivity(intent)
        } catch (_: ActivityNotFoundException) {
            // Bez podešavanja ostaje samo poruka da lokacija nije dozvoljena.
        }
    }

    private fun answerAll(result: NativeLocation) {
        val callbacks = waitingForPermission.toList()
        waitingForPermission.clear()
        for (callback in callbacks) callback(Result.success(result))
    }

    private fun hasLocationPermission(context: Context) =
        granted(context, Manifest.permission.ACCESS_FINE_LOCATION) ||
            granted(context, Manifest.permission.ACCESS_COARSE_LOCATION)

    private fun granted(context: Context, permission: String) =
        ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED

    @SuppressLint("MissingPermission")
    private fun read(context: Context, callback: (Result<NativeLocation>) -> Unit) {
        val manager = context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (manager == null) {
            callback(Result.success(unavailable()))
            return
        }
        try {
            // Kod približne dozvole sme samo mrežni izvor; GPS traži preciznu.
            val sources = buildList {
                if (enabled(manager, LocationManager.NETWORK_PROVIDER)) add(LocationManager.NETWORK_PROVIDER)
                if (granted(context, Manifest.permission.ACCESS_FINE_LOCATION) &&
                    enabled(manager, LocationManager.GPS_PROVIDER)
                ) {
                    add(LocationManager.GPS_PROVIDER)
                }
            }
            val lastKnown = lastKnown(manager)
            if (sources.isEmpty()) {
                // Servisi za lokaciju su isključeni; poslednja poznata je bolja od ničega.
                callback(Result.success(lastKnown?.let(::found) ?: unavailable()))
                return
            }
            requestFresh(context, manager, sources.first(), lastKnown, callback)
        } catch (_: SecurityException) {
            // Dozvola je povučena između provere i čitanja.
            callback(Result.success(denied()))
        }
    }

    private fun enabled(manager: LocationManager, provider: String) =
        try {
            manager.isProviderEnabled(provider)
        } catch (_: Exception) {
            false
        }

    @SuppressLint("MissingPermission")
    private fun lastKnown(manager: LocationManager): Location? =
        manager.getProviders(true)
            .mapNotNull { provider ->
                try {
                    manager.getLastKnownLocation(provider)
                } catch (_: SecurityException) {
                    null
                }
            }
            .maxByOrNull { it.time }

    /**
     * Novo čitanje; ako ne stigne za [TIMEOUT_MS], odgovara se poslednjom poznatom lokacijom, a kada je
     * nema, `unavailable`. Odgovor se šalje tačno jednom.
     */
    @SuppressLint("MissingPermission")
    private fun requestFresh(
        context: Context,
        manager: LocationManager,
        provider: String,
        lastKnown: Location?,
        callback: (Result<NativeLocation>) -> Unit,
    ) {
        var answered = false
        var timeout: Runnable? = null
        var cancel: () -> Unit = {}

        fun answer(location: Location?) {
            if (answered) return
            answered = true
            timeout?.let(main::removeCallbacks)
            cancel()
            callback(Result.success((location ?: lastKnown)?.let(::found) ?: unavailable()))
        }

        timeout = Runnable { answer(null) }
        main.postDelayed(timeout, TIMEOUT_MS)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val signal = CancellationSignal()
            cancel = { signal.cancel() }
            manager.getCurrentLocation(provider, signal, ContextCompat.getMainExecutor(context)) { answer(it) }
        } else {
            val listener = LocationListener { answer(it) }
            cancel = { manager.removeUpdates(listener) }
            @Suppress("DEPRECATION")
            manager.requestSingleUpdate(provider, listener, Looper.getMainLooper())
        }
    }

    private fun found(location: Location) =
        NativeLocation(NativeLocationStatus.FOUND, location.latitude, location.longitude)

    private fun denied() = NativeLocation(NativeLocationStatus.DENIED)

    private fun unavailable() = NativeLocation(NativeLocationStatus.UNAVAILABLE)

    private companion object {
        const val PERMISSION_REQUEST = 7301
        const val PREFERENCES = "terenzo_location"
        const val ASKED = "permission_asked"
        const val TIMEOUT_MS = 10_000L
    }
}
