package id.sch.smksalafiyahsyafiiyah.safiyah_mobile

import io.flutter.embedding.android.FlutterFragmentActivity


import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

// FlutterFragmentActivity wajib untuk local_auth (sidik jari/Face ID)
class MainActivity : FlutterFragmentActivity() {
    private fun sessionKey(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val alias = "safiyah.session.v1"
        (store.getKey(alias, null) as? SecretKey)?.let { return it }
        return KeyGenerator.getInstance("AES", "AndroidKeyStore").apply {
            init(KeyGenParameterSpec.Builder(alias,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build())
        }.generateKey()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Buka Pengaturan Notifikasi aplikasi (izin ditolak permanen).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "safiyah/settings")
            .setMethodCallHandler { call, result ->
                if (call.method != "openNotificationSettings") {
                    result.notImplemented()
                } else {
                    try {
                        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        } else {
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                .setData(Uri.parse("package:$packageName"))
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        try {
                            startActivity(
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                    .setData(Uri.parse("package:$packageName")))
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                }
            }
        val file = AtomicFile(File(noBackupFilesDir, "session.v1"))
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "safiyah/session")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "clear" -> { file.delete(); result.success(null) }
                        "read" -> {
                            val data = try { file.readFully() } catch (_: java.io.FileNotFoundException) { null }
                            if (data == null) result.success(null)
                            else {
                                val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                                cipher.init(Cipher.DECRYPT_MODE, sessionKey(), GCMParameterSpec(128, data, 0, 12))
                                result.success(String(cipher.doFinal(data, 12, data.size - 12), Charsets.UTF_8))
                            }
                        }
                        "write" -> {
                            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                            cipher.init(Cipher.ENCRYPT_MODE, sessionKey())
                            val data = cipher.iv + cipher.doFinal((call.arguments as String).toByteArray())
                            val output = file.startWrite()
                            try {
                                output.write(data)
                                file.finishWrite(output)
                            } catch (e: Exception) {
                                file.failWrite(output)
                                throw e
                            }
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) {
                    result.error("storage", "Penyimpanan sesi gagal", null)
                }
            }
    }
}
