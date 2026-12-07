package com.salesmarker.`in`

import android.Manifest
import android.app.Activity
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val BLUETOOTH_CHANNEL = "com.billx.app/bluetooth"
        private const val REQUEST_ENABLE_BT = 7102
    }

    private var pendingBluetoothEnableResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BLUETOOTH_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestEnableBluetooth" -> handleRequestEnableBluetooth(result)
                "openBluetoothSettings" -> result.success(openSystemBluetoothSettings())
                else -> result.notImplemented()
            }
        }
    }

    private fun handleRequestEnableBluetooth(result: MethodChannel.Result) {
        val adapter = resolveBluetoothAdapter()
        if (adapter == null) {
            result.success(false)
            return
        }
        if (adapter.isEnabled) {
            result.success(true)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val connectGranted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.BLUETOOTH_CONNECT,
            ) == PackageManager.PERMISSION_GRANTED
            if (!connectGranted) {
                result.error(
                    "PERMISSION_DENIED",
                    "Bluetooth Connect permission not granted.",
                    null,
                )
                return
            }
        }

        pendingBluetoothEnableResult?.success(false)
        pendingBluetoothEnableResult = result

        try {
            val enableIntent = Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE)
            @Suppress("DEPRECATION")
            startActivityForResult(enableIntent, REQUEST_ENABLE_BT)
        } catch (_: Exception) {
            pendingBluetoothEnableResult = null
            openSystemBluetoothSettings()
            result.success(adapter.isEnabled)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == REQUEST_ENABLE_BT) {
            val callback = pendingBluetoothEnableResult
            pendingBluetoothEnableResult = null
            val enabled = resultCode == Activity.RESULT_OK ||
                (resolveBluetoothAdapter()?.isEnabled == true)
            callback?.success(enabled)
        }
    }

    private fun resolveBluetoothAdapter(): BluetoothAdapter? {
        val manager = getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        return manager?.adapter
    }

    private fun openSystemBluetoothSettings(): Boolean {
        val bluetoothIntent = Intent(Settings.ACTION_BLUETOOTH_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return try {
            startActivity(bluetoothIntent)
            true
        } catch (_: Exception) {
            try {
                startActivity(
                    Intent(Settings.ACTION_SETTINGS).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    },
                )
                true
            } catch (_: Exception) {
                false
            }
        }
    }
}
