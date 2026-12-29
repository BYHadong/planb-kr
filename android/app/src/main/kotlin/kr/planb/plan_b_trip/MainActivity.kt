package kr.planb.plan_b_trip

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val LOCATION_CHANNEL = "kr.planb.plan_b_trip/location"
        private const val LOCATION_PERMISSION_REQUEST_CODE = 4101
        private const val CURRENT_LOCATION_TIMEOUT_MS = 3500L
    }

    private var pendingLocationResult: MethodChannel.Result? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LOCATION_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "getCurrentPosition") {
                    handleGetCurrentPosition(result)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun handleGetCurrentPosition(result: MethodChannel.Result) {
        try {
            if (!hasLocationPermission()) {
                pendingLocationResult = result
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(
                        Manifest.permission.ACCESS_FINE_LOCATION,
                        Manifest.permission.ACCESS_COARSE_LOCATION
                    ),
                    LOCATION_PERMISSION_REQUEST_CODE
                )
                return
            }
            fetchBestLocation(result)
        } catch (e: Exception) {
            result.error("location_error", e.message ?: "위치 조회 오류", null)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != LOCATION_PERMISSION_REQUEST_CODE) return

        val pending = pendingLocationResult ?: return
        pendingLocationResult = null

        val granted = grantResults.any { it == PackageManager.PERMISSION_GRANTED }
        if (!granted) {
            pending.error("permission_denied", "위치 권한이 거부되었습니다.", null)
            return
        }
        try {
            fetchBestLocation(pending)
        } catch (e: Exception) {
            pending.error("location_error", e.message ?: "위치 조회 오류", null)
        }
    }

    private fun hasLocationPermission(): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    private fun fetchBestLocation(result: MethodChannel.Result) {
        val manager = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (manager == null) {
            result.error("unsupported", "위치 서비스를 사용할 수 없습니다.", null)
            return
        }

        val gpsEnabled = try {
            manager.isProviderEnabled(LocationManager.GPS_PROVIDER)
        } catch (_: Exception) {
            false
        }
        val networkEnabled = try {
            manager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        } catch (_: Exception) {
            false
        }
        if (!gpsEnabled && !networkEnabled) {
            result.error("service_disabled", "기기 위치 서비스가 꺼져 있습니다.", null)
            return
        }

        val freshestLastKnown = getFreshestLastKnownLocation(manager)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val provider = if (gpsEnabled) {
                LocationManager.GPS_PROVIDER
            } else {
                LocationManager.NETWORK_PROVIDER
            }
            val cancellationSignal = CancellationSignal()
            var completed = false

            val timeoutRunnable = Runnable {
                if (!completed) {
                    completed = true
                    cancellationSignal.cancel()
                    if (freshestLastKnown != null) {
                        result.success(locationToMap(freshestLastKnown))
                    } else {
                        result.error("timeout", "현재 위치를 가져오는 시간이 초과되었습니다.", null)
                    }
                }
            }
            mainHandler.postDelayed(timeoutRunnable, CURRENT_LOCATION_TIMEOUT_MS)

            try {
                manager.getCurrentLocation(
                    provider,
                    cancellationSignal,
                    ContextCompat.getMainExecutor(this)
                ) { location ->
                    if (!completed) {
                        completed = true
                        mainHandler.removeCallbacks(timeoutRunnable)
                        val chosen = location ?: freshestLastKnown
                        if (chosen != null) {
                            result.success(locationToMap(chosen))
                        } else {
                            result.error("timeout", "현재 위치를 확인할 수 없습니다.", null)
                        }
                    }
                }
            } catch (_: Exception) {
                if (!completed) {
                    completed = true
                    mainHandler.removeCallbacks(timeoutRunnable)
                    if (freshestLastKnown != null) {
                        result.success(locationToMap(freshestLastKnown))
                    } else {
                        result.error("timeout", "현재 위치를 가져오지 못했습니다.", null)
                    }
                }
            }
        } else {
            if (freshestLastKnown != null) {
                result.success(locationToMap(freshestLastKnown))
            } else {
                result.error("timeout", "최근 위치 정보가 없습니다.", null)
            }
        }
    }

    private fun getFreshestLastKnownLocation(manager: LocationManager): Location? {
        val providers = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER,
            LocationManager.PASSIVE_PROVIDER
        )
        var best: Location? = null
        for (provider in providers) {
            val candidate = try {
                manager.getLastKnownLocation(provider)
            } catch (_: SecurityException) {
                null
            } catch (_: Exception) {
                null
            }
            if (candidate != null && (best == null || candidate.time > best.time)) {
                best = candidate
            }
        }
        return best
    }

    private fun locationToMap(location: Location): Map<String, Any> {
        return mapOf(
            "lat" to location.latitude,
            "lng" to location.longitude,
            "accuracy" to location.accuracy.toDouble()
        )
    }
}
