package app.mood.reader

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import android.webkit.MimeTypeMap
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val importExecutor = Executors.newSingleThreadExecutor()
    private var importChannel: MethodChannel? = null
    private var pendingIncomingUri: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        importChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mood/import")
        importChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumeInitialUri" -> {
                    result.success(pendingIncomingUri)
                    pendingIncomingUri = null
                }
                "materializeContentUri" -> materializeUri(call.arguments as? String, result)
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mood/icon").setMethodCallHandler { call, result ->
            when (call.method) {
                "setLauncherIcon" -> {
                    val slot = (call.arguments as? Map<*, *>)?.get("slot") as? String
                    if (slot == null) {
                        result.error("bad_args", "slot is required", null)
                    } else {
                        try {
                            setLauncherIcon(slot)
                            result.success(null)
                        } catch (error: Exception) {
                            result.error("icon_switch_failed", error.message, null)
                        }
                    }
                }
                "getEnabledIconSlot" -> {
                    try {
                        result.success(enabledIconSlot())
                    } catch (error: Exception) {
                        result.error("icon_query_failed", error.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        captureSharedUri(intent, notifyDart = false)
    }

    private fun enabledIconSlot(): String {
        val components = mapOf(
            "default" to ".IconAliasDefault",
            "powder-alt" to ".IconAliasPowderAlt",
            "light" to ".IconAliasLight",
            "dark" to ".IconAliasDark",
        )
        val pm = packageManager
        for ((key, alias) in components) {
            val component = ComponentName(packageName, packageName + alias)
            if (pm.getComponentEnabledSetting(component) == PackageManager.COMPONENT_ENABLED_STATE_ENABLED) {
                return key
            }
        }
        // Nothing explicitly enabled: fresh install, the manifest default wins.
        return "default"
    }

    private fun setLauncherIcon(slot: String) {
        val components = mapOf(
            "default" to ".IconAliasDefault",
            "powder-alt" to ".IconAliasPowderAlt",
            "light" to ".IconAliasLight",
            "dark" to ".IconAliasDark",
        )
        val target = components[slot] ?: throw IllegalArgumentException("unknown icon slot: $slot")
        val pm = packageManager
        for ((key, alias) in components) {
            val desired = if (key == slot) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            } else {
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            }
            val component = ComponentName(packageName, packageName + alias)
            if (pm.getComponentEnabledSetting(component) != desired) {
                pm.setComponentEnabledSetting(
                    component,
                    desired,
                    PackageManager.DONT_KILL_APP,
                )
            }
        }
        // The target activity itself must stay enabled or every alias dies
        // with it; the launcher entries live exclusively on the aliases.
        val main = ComponentName(packageName, "$packageName.MainActivity")
        if (pm.getComponentEnabledSetting(main) == PackageManager.COMPONENT_ENABLED_STATE_DISABLED) {
            pm.setComponentEnabledSetting(
                main,
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
                PackageManager.DONT_KILL_APP,
            )
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureSharedUri(intent, notifyDart = true)
    }

    override fun onDestroy() {
        importExecutor.shutdown()
        super.onDestroy()
    }

    private fun captureSharedUri(intent: Intent?, notifyDart: Boolean) {
        val uri = when (intent?.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> firstStreamUri(intent)
            Intent.ACTION_SEND_MULTIPLE -> firstStreamListUri(intent)
            else -> null
        } ?: return

        if (notifyDart) {
            importChannel?.invokeMethod("incomingFile", uri.toString())
        } else {
            pendingIncomingUri = uri.toString()
        }
    }

    private fun firstStreamUri(intent: Intent): Uri? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri
        }
    }

    private fun firstStreamListUri(intent: Intent): Uri? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)?.firstOrNull()
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)?.firstOrNull()
        }
    }

    private fun materializeUri(value: String?, result: MethodChannel.Result) {
        if (value.isNullOrBlank()) {
            result.error("invalid_uri", "Incoming file URI is empty", null)
            return
        }
        val uri = Uri.parse(value)
        importExecutor.execute {
            try {
                val metadata = resolveMetadata(uri)
                val extension = metadata.name
                    ?.substringAfterLast('.', "")
                    ?.takeIf { it.isNotBlank() }
                    ?: MimeTypeMap.getSingleton()
                        .getExtensionFromMimeType(contentResolver.getType(uri))
                    ?: "book"
                val incomingDirectory = File(cacheDir, "incoming").apply { mkdirs() }
                val target = File(
                    incomingDirectory,
                    "${UUID.randomUUID()}.${extension.lowercase()}",
                )
                contentResolver.openInputStream(uri)?.use { input ->
                    target.outputStream().use { output -> input.copyTo(output) }
                } ?: throw IllegalStateException("Unable to open incoming file")

                runOnUiThread {
                    result.success(
                        mapOf(
                            "path" to target.absolutePath,
                            "displayName" to metadata.name,
                            "size" to metadata.size,
                        ),
                    )
                }
            } catch (error: Exception) {
                runOnUiThread {
                    result.error("materialize_failed", error.message, null)
                }
            }
        }
    }

    private fun resolveMetadata(uri: Uri): IncomingFileMetadata {
        var name: String? = null
        var size: Int? = null
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            if (cursor.moveToFirst()) {
                val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE)
                if (nameIndex >= 0) {
                    name = cursor.getString(nameIndex)
                }
                if (sizeIndex >= 0 && !cursor.isNull(sizeIndex)) {
                    size = cursor.getLong(sizeIndex).coerceAtMost(Int.MAX_VALUE.toLong()).toInt()
                }
            }
        }
        return IncomingFileMetadata(name, size)
    }

    private data class IncomingFileMetadata(val name: String?, val size: Int?)
}
