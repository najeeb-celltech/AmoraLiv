package com.amoraliv.app

import android.app.AppOpsManager
import android.app.PictureInPictureParams
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Process
import android.provider.Settings
import android.util.Rational
import android.view.WindowManager
import androidx.activity.SystemBarStyle
import androidx.activity.enableEdgeToEdge
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Razorpay Standard Checkout requires a FragmentActivity. FlutterActivity
// alone makes the native checkout return PAYMENT_ERROR ("Payment failed").
class MainActivity : FlutterFragmentActivity() {
    private val pipChannel = "com.amoraliv.app/pip"
    private var pipMethodChannel: MethodChannel? = null
    private var isPipEligible = false
    private var isMaxBrightnessActive = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Always reset window brightness to normal system default on engine startup / restart.
        resetWindowBrightness()
        isPipEligible = false
        updateAutoPipParams(false)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, pipChannel)
        pipMethodChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "openPipSettings" -> {
                    val opened = openPipPermissionSettings()
                    if (opened) {
                        result.success(true)
                    } else {
                        openAppSettingsFallback()
                        result.success(true)
                    }
                }
                "isPipPermissionGranted" -> {
                    result.success(checkPipPermission())
                }
                "isPipSupported" -> {
                    result.success(checkPipSupported())
                }
                "updatePipState" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    isPipEligible = enabled
                    updateAutoPipParams(enabled)
                    result.success(true)
                }
                "enterPip" -> {
                    val entered = enterPip()
                    result.success(entered)
                }
                "setMaxBrightness" -> {
                    runOnUiThread {
                        try {
                            isMaxBrightnessActive = true
                            val params = window.attributes
                            params.screenBrightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL
                            window.attributes = params
                        } catch (_: Exception) {}
                        result.success(true)
                    }
                }
                "restoreBrightness" -> {
                    runOnUiThread {
                        resetWindowBrightness()
                        result.success(true)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun checkPipPermission(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val appOps = getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager
            return if (appOps != null) {
                val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    appOps.unsafeCheckOpNoThrow(
                        AppOpsManager.OPSTR_PICTURE_IN_PICTURE,
                        Process.myUid(),
                        packageName
                    )
                } else {
                    appOps.checkOpNoThrow(
                        AppOpsManager.OPSTR_PICTURE_IN_PICTURE,
                        Process.myUid(),
                        packageName
                    )
                }
                mode == AppOpsManager.MODE_ALLOWED
            } else {
                true
            }
        }
        return false
    }

    private fun checkPipSupported(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
        } else {
            false
        }
    }

    private fun updateAutoPipParams(enabled: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                val paramsBuilder = PictureInPictureParams.Builder()
                    .setAspectRatio(Rational(9, 16))
                    .setAutoEnterEnabled(enabled && checkPipPermission())
                setPictureInPictureParams(paramsBuilder.build())
            } catch (_: Exception) {}
        }
    }

    private fun enterPip(): Boolean {
        if (!isPipEligible) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && checkPipSupported() && checkPipPermission()) {
            return try {
                val paramsBuilder = PictureInPictureParams.Builder()
                    .setAspectRatio(Rational(9, 16))
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    paramsBuilder.setAutoEnterEnabled(isPipEligible)
                }
                enterPictureInPictureMode(paramsBuilder.build())
            } catch (_: Exception) {
                false
            }
        }
        return false
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (isPipEligible && checkPipPermission() && checkPipSupported()) {
            enterPip()
        }
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        pipMethodChannel?.invokeMethod("onPipModeChanged", isInPictureInPictureMode)
    }

    private fun openPipPermissionSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return false
        }

        // 1. Direct app-specific Picture-in-Picture screen with package URI
        try {
            val appPipUriIntent = Intent("android.settings.PICTURE_IN_PICTURE_SETTINGS", Uri.parse("package:$packageName")).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(appPipUriIntent)
            return true
        } catch (_: Exception) {}

        // 2. Direct system Picture-in-Picture intent with package extras
        try {
            val pipIntent = Intent("android.settings.PICTURE_IN_PICTURE_SETTINGS").apply {
                putExtra(Intent.EXTRA_PACKAGE_NAME, packageName)
                putExtra("package", packageName)
                putExtra("android.provider.extra.APP_PACKAGE", packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(pipIntent)
            return true
        } catch (_: Exception) {}

        // 2. Direct component: AppPictureInPictureSettingsActivity (AOSP / Pixel / Motorola / Sony)
        try {
            val appPipIntent = Intent().apply {
                setClassName("com.android.settings", "com.android.settings.Settings\$AppPictureInPictureSettingsActivity")
                putExtra(Intent.EXTRA_PACKAGE_NAME, packageName)
                putExtra("package", packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(appPipIntent)
            return true
        } catch (_: Exception) {}

        // 3. Direct component: PictureInPictureSettingsActivity
        try {
            val pipSettingsActivityIntent = Intent().apply {
                setClassName("com.android.settings", "com.android.settings.Settings\$PictureInPictureSettingsActivity")
                putExtra(Intent.EXTRA_PACKAGE_NAME, packageName)
                putExtra("package", packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(pipSettingsActivityIntent)
            return true
        } catch (_: Exception) {}

        // 4. Samsung One UI Picture-in-Picture / Special access
        try {
            val samsungIntent = Intent().apply {
                setClassName("com.android.settings", "com.samsung.android.settings.specialaccess.pictureinpicture.PictureInPictureSettings")
                putExtra(Intent.EXTRA_PACKAGE_NAME, packageName)
                putExtra("package", packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(samsungIntent)
            return true
        } catch (_: Exception) {}

        // 5. Xiaomi MIUI / HyperOS Special permissions
        try {
            val miuiIntent = Intent("miui.intent.action.APP_PERM_EDITOR").apply {
                setClassName("com.miui.securitycenter", "com.miui.permcenter.permissions.PermissionsEditorActivity")
                putExtra("extra_pkgname", packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(miuiIntent)
            return true
        } catch (_: Exception) {}

        // 6. Special App Access settings
        try {
            val specialAccessIntent = Intent("android.settings.MANAGE_SPECIAL_APP_ACCESSES_SETTINGS").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(specialAccessIntent)
            return true
        } catch (_: Exception) {}

        // 7. General Special App Access settings fallback
        try {
            val specialAccessFallback = Intent("android.settings.SPECIAL_APP_ACCESS_SETTINGS").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(specialAccessFallback)
            return true
        } catch (_: Exception) {}

        return false
    }

    private fun openAppSettingsFallback() {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.parse("package:$packageName")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // Configure native AndroidX edge-to-edge with completely transparent scrims
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.auto(Color.TRANSPARENT, Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.auto(Color.TRANSPARENT, Color.TRANSPARENT)
        )
        super.onCreate(savedInstanceState)
        configureWindowBars()
        enableHighRefreshRate()
    }

    private fun resetWindowBrightness() {
        try {
            val params = window.attributes
            if (isMaxBrightnessActive ||
                params.screenBrightness != WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
            ) {
                isMaxBrightnessActive = false
                params.screenBrightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                window.attributes = params
            } else {
                isMaxBrightnessActive = false
            }
        } catch (_: Exception) {}
    }

    override fun onPause() {
        if (isMaxBrightnessActive) {
            resetWindowBrightness()
        }
        super.onPause()
    }

    override fun onPostResume() {
        super.onPostResume()
        configureWindowBars()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            configureWindowBars()
        }
    }

    private fun configureWindowBars() {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        window.clearFlags(WindowManager.LayoutParams.FLAG_TRANSLUCENT_STATUS)
        window.clearFlags(WindowManager.LayoutParams.FLAG_TRANSLUCENT_NAVIGATION)
        window.addFlags(WindowManager.LayoutParams.FLAG_DRAWS_SYSTEM_BAR_BACKGROUNDS)
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.attributes.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isStatusBarContrastEnforced = false
            window.isNavigationBarContrastEnforced = false
        }
    }

    private fun enableHighRefreshRate() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    display
                } else {
                    @Suppress("DEPRECATION")
                    window.windowManager.defaultDisplay
                }
                val modes = display?.supportedModes
                val maxMode = modes?.maxByOrNull { it.refreshRate }
                if (maxMode != null) {
                    val params = window.attributes
                    params.preferredDisplayModeId = maxMode.modeId
                    window.attributes = params
                }
            } catch (_: Exception) {}
        }
    }
}
