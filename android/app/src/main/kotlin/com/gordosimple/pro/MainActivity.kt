package com.gordosimple.pro

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterFragmentActivity() {
    private val keyAlias = "gordo_simple_datakey"
    private val transformation = "AES/GCM/NoPadding"
    private val ivSize = 12

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gordo_secure")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "ensureKey" -> {
                            ensureKey()
                            result.success(true)
                        }
                        "encrypt" ->
                            result.success(
                                encrypt(call.argument<String>("text") ?: "")
                            )
                        "decrypt" ->
                            result.success(
                                decrypt(call.argument<String>("payload") ?: "")
                            )
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("crypto_error", e.message, null)
                }
            }
    }

    private fun keyStore(): KeyStore =
        KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

    private fun ensureKey() {
        val store = keyStore()
        if (store.containsAlias(keyAlias)) return
        val generator =
            KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        val spec =
            KeyGenParameterSpec.Builder(
                    keyAlias,
                    KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
                )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .setRandomizedEncryptionRequired(true)
                .build()
        generator.init(spec)
        generator.generateKey()
    }

    private fun encrypt(text: String): String {
        ensureKey()
        val cipher = Cipher.getInstance(transformation)
        cipher.init(Cipher.ENCRYPT_MODE, keyStore().getKey(keyAlias, null))
        val encrypted = cipher.doFinal(text.toByteArray(Charsets.UTF_8))
        return Base64.encodeToString(cipher.iv + encrypted, Base64.NO_WRAP)
    }

    private fun decrypt(payload: String): String {
        ensureKey()
        val data = Base64.decode(payload, Base64.NO_WRAP)
        val iv = data.copyOfRange(0, ivSize)
        val encrypted = data.copyOfRange(ivSize, data.size)
        val cipher = Cipher.getInstance(transformation)
        cipher.init(
            Cipher.DECRYPT_MODE,
            keyStore().getKey(keyAlias, null),
            GCMParameterSpec(128, iv),
        )
        return String(cipher.doFinal(encrypted), Charsets.UTF_8)
    }
}
