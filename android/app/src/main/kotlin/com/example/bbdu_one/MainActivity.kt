package com.example.bbdu_one

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.core.content.FileProvider
import java.io.File
import java.io.FileOutputStream
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "bbdu_one/native"
    private val preferenceName = "bbdu_one_preferences"
    private val savedKey = "saved_item_ids"
    private val studyTasksKey = "study_tasks_json"
    private val attendanceKey = "attendance_json"
    private val appPreferencesKey = "app_preferences_json"
    private val locationPermissionRequestCode = 7324
    private val locationManager by lazy {
        getSystemService(LOCATION_SERVICE) as LocationManager
    }
    private val locationHandler = Handler(Looper.getMainLooper())
    private var permissionResult: MethodChannel.Result? = null
    private var currentLocationResult: MethodChannel.Result? = null
    private var currentLocationListener: LocationListener? = null
    private var locationEventSink: EventChannel.EventSink? = null
    private var locationStreamListener: LocationListener? = null
    private val currentLocationTimeout = Runnable {
        currentLocationResult?.error(
            "location_timeout",
            "The device did not return a location fix.",
            null,
        )
        currentLocationResult = null
        currentLocationListener?.let { listener ->
            runCatching { locationManager.removeUpdates(listener) }
        }
        currentLocationListener = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "loadSavedIds" -> {
                        val ids = getSharedPreferences(preferenceName, MODE_PRIVATE)
                            .getStringSet(savedKey, emptySet())
                            ?.toList()
                            ?: emptyList()
                        result.success(ids)
                    }
                    "saveIds" -> {
                        val ids = call.argument<List<String>>("ids") ?: emptyList()
                        getSharedPreferences(preferenceName, MODE_PRIVATE)
                            .edit()
                            .putStringSet(savedKey, ids.toSet())
                            .apply()
                        result.success(null)
                    }
                    "loadStudyTasks" -> {
                        result.success(
                            getSharedPreferences(preferenceName, MODE_PRIVATE)
                                .getString(studyTasksKey, null),
                        )
                    }
                    "saveStudyTasks" -> {
                        val tasks = call.argument<String>("tasks") ?: "[]"
                        getSharedPreferences(preferenceName, MODE_PRIVATE)
                            .edit()
                            .putString(studyTasksKey, tasks)
                            .apply()
                        result.success(null)
                    }
                    "loadAttendance" -> {
                        result.success(
                            getSharedPreferences(preferenceName, MODE_PRIVATE)
                                .getString(attendanceKey, null),
                        )
                    }
                    "saveAttendance" -> {
                        val attendance = call.argument<String>("attendance") ?: "{}"
                        getSharedPreferences(preferenceName, MODE_PRIVATE)
                            .edit()
                            .putString(attendanceKey, attendance)
                            .apply()
                        result.success(null)
                    }
                    "loadPreferences" -> {
                        result.success(
                            getSharedPreferences(preferenceName, MODE_PRIVATE)
                                .getString(appPreferencesKey, null),
                        )
                    }
                    "savePreferences" -> {
                        val preferences = call.argument<String>("preferences") ?: "{}"
                        getSharedPreferences(preferenceName, MODE_PRIVATE)
                            .edit()
                            .putString(appPreferencesKey, preferences)
                            .apply()
                        result.success(null)
                    }
                    "exportReceipt" -> exportReceipt(call.arguments as? Map<*, *>, result)
                    "requestLocationPermission" -> requestLocationPermission(result)
                    "getCurrentLocation" -> getCurrentLocation(result)
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "bbdu_one/location")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    locationEventSink = events
                    startLocationUpdates(events)
                }

                override fun onCancel(arguments: Any?) {
                    stopLocationUpdates()
                }
            })
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == locationPermissionRequestCode) {
            val granted = grantResults.any { it == PackageManager.PERMISSION_GRANTED }
            permissionResult?.success(granted)
            permissionResult = null
        }
    }

    override fun onDestroy() {
        stopLocationUpdates()
        currentLocationResult = null
        currentLocationListener?.let { listener ->
            runCatching { locationManager.removeUpdates(listener) }
        }
        super.onDestroy()
    }

    private fun hasLocationPermission(): Boolean =
        checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED ||
            checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

    private fun requestLocationPermission(result: MethodChannel.Result) {
        if (hasLocationPermission()) {
            result.success(true)
            return
        }
        permissionResult = result
        requestPermissions(
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION,
            ),
            locationPermissionRequestCode,
        )
    }

    private fun getCurrentLocation(result: MethodChannel.Result) {
        if (!hasLocationPermission()) {
            result.error("permission_required", "Location permission is required.", null)
            return
        }
        val mostRecent = runCatching {
            locationManager.getProviders(true)
                .mapNotNull { provider -> locationManager.getLastKnownLocation(provider) }
                .maxByOrNull { location -> location.time }
        }.getOrNull()
        if (mostRecent != null && System.currentTimeMillis() - mostRecent.time < 45_000) {
            result.success(locationPayload(mostRecent))
            return
        }

        val providers = runCatching { locationManager.getProviders(true) }.getOrDefault(emptyList())
        if (providers.isEmpty()) {
            result.error("location_disabled", "No device location provider is enabled.", null)
            return
        }
        currentLocationResult = result
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                val pendingResult = currentLocationResult ?: return
                currentLocationResult = null
                locationHandler.removeCallbacks(currentLocationTimeout)
                runCatching { locationManager.removeUpdates(this) }
                currentLocationListener = null
                pendingResult.success(locationPayload(location))
            }
        }
        currentLocationListener = listener
        try {
            providers.forEach { provider ->
                locationManager.requestLocationUpdates(
                    provider,
                    1_000L,
                    0f,
                    listener,
                    Looper.getMainLooper(),
                )
            }
            locationHandler.postDelayed(currentLocationTimeout, 15_000L)
        } catch (error: SecurityException) {
            currentLocationResult = null
            currentLocationListener = null
            result.error("permission_required", "Location permission is required.", error.message)
        } catch (error: Exception) {
            currentLocationResult = null
            currentLocationListener = null
            result.error("location_unavailable", "Could not read device location.", error.message)
        }
    }

    private fun startLocationUpdates(events: EventChannel.EventSink) {
        if (!hasLocationPermission()) {
            events.error("permission_required", "Allow location access to show your position.", null)
            return
        }
        val providers = runCatching { locationManager.getProviders(true) }.getOrDefault(emptyList())
        if (providers.isEmpty()) {
            events.error("location_disabled", "No device location provider is enabled.", null)
            return
        }
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                events.success(locationPayload(location))
            }
        }
        locationStreamListener = listener
        try {
            providers.forEach { provider ->
                locationManager.requestLocationUpdates(
                    provider,
                    2_000L,
                    4f,
                    listener,
                    Looper.getMainLooper(),
                )
            }
        } catch (error: SecurityException) {
            locationStreamListener = null
            events.error("permission_required", "Allow location access to show your position.", error.message)
        } catch (error: Exception) {
            locationStreamListener = null
            events.error("location_unavailable", "Live location is unavailable.", error.message)
        }
    }

    private fun stopLocationUpdates() {
        locationEventSink = null
        locationStreamListener?.let { listener ->
            runCatching { locationManager.removeUpdates(listener) }
        }
        locationStreamListener = null
    }

    private fun locationPayload(location: Location): Map<String, Double> = mapOf(
        "latitude" to location.latitude,
        "longitude" to location.longitude,
        "accuracy" to location.accuracy.toDouble(),
    )

    private fun exportReceipt(arguments: Map<*, *>?, result: MethodChannel.Result) {
        val receiptId = arguments?.get("receiptId")?.toString().orEmpty()
        val studentName = arguments?.get("studentName")?.toString().orEmpty()
        val program = arguments?.get("program")?.toString().orEmpty()
        val description = arguments?.get("description")?.toString().orEmpty()
        val amount = arguments?.get("amount")?.toString().orEmpty()
        val paidOn = arguments?.get("paidOn")?.toString().orEmpty()
        if (receiptId.isBlank() || amount.isBlank()) {
            result.error("invalid_receipt", "Receipt details are incomplete.", null)
            return
        }

        val document = PdfDocument()
        try {
            val page = document.startPage(PdfDocument.PageInfo.Builder(595, 842, 1).create())
            drawReceipt(page.canvas, receiptId, studentName, program, description, amount, paidOn)
            document.finishPage(page)

            val receiptDirectory = File(cacheDir, "receipts").apply { mkdirs() }
            val outputFile = File(receiptDirectory, "$receiptId.pdf")
            FileOutputStream(outputFile).use { document.writeTo(it) }
            val contentUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                outputFile,
            )
            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                type = "application/pdf"
                putExtra(Intent.EXTRA_STREAM, contentUri)
                putExtra(Intent.EXTRA_SUBJECT, "Sample BBDU Campus receipt $receiptId")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(shareIntent, "Share sample receipt"))
            result.success(null)
        } catch (error: Exception) {
            result.error("receipt_export_failed", "Could not create the sample receipt.", error.message)
        } finally {
            document.close()
        }
    }

    private fun drawReceipt(
        canvas: Canvas,
        receiptId: String,
        studentName: String,
        program: String,
        description: String,
        amount: String,
        paidOn: String,
    ) {
        val ink = android.graphics.Color.rgb(27, 43, 42)
        val muted = android.graphics.Color.rgb(92, 106, 104)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        canvas.drawColor(android.graphics.Color.WHITE)
        paint.color = ink
        paint.textSize = 30f
        paint.typeface = Typeface.create("sans-serif", Typeface.BOLD)
        canvas.drawText("BBDU Campus", 48f, 84f, paint)
        paint.color = muted
        paint.textSize = 13f
        paint.typeface = Typeface.create("sans-serif", Typeface.NORMAL)
        canvas.drawText("DEMO RECEIPT  •  NOT A UNIVERSITY PAYMENT RECORD", 48f, 112f, paint)
        paint.color = ink
        paint.strokeWidth = 2f
        canvas.drawLine(48f, 139f, 547f, 139f, paint)
        paint.textSize = 23f
        paint.typeface = Typeface.create("sans-serif", Typeface.BOLD)
        canvas.drawText("Fee receipt", 48f, 187f, paint)

        val rows = listOf(
            "Receipt number" to receiptId,
            "Student" to studentName,
            "Program" to program,
            "Description" to description,
            "Paid on" to paidOn,
        )
        var y = 240f
        rows.forEach { (label, value) ->
            paint.color = muted
            paint.textSize = 12f
            paint.typeface = Typeface.create("sans-serif", Typeface.NORMAL)
            canvas.drawText(label.uppercase(), 48f, y, paint)
            paint.color = ink
            paint.textSize = 16f
            paint.typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            canvas.drawText(value.take(58), 48f, y + 25f, paint)
            y += 77f
        }

        paint.color = android.graphics.Color.rgb(255, 227, 216)
        canvas.drawRoundRect(48f, 615f, 547f, 708f, 18f, 18f, paint)
        paint.color = ink
        paint.textSize = 13f
        paint.typeface = Typeface.create("sans-serif", Typeface.BOLD)
        canvas.drawText("SAMPLE AMOUNT", 70f, 651f, paint)
        paint.textSize = 25f
        canvas.drawText(amount, 70f, 684f, paint)
        paint.color = muted
        paint.textSize = 11f
        paint.typeface = Typeface.create("sans-serif", Typeface.NORMAL)
        canvas.drawText("For app demonstration only. This does not confirm any real fee payment.", 48f, 759f, paint)
    }
}
