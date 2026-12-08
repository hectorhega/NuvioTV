package com.nuvio.tv.nova

import android.content.Context
import android.os.Build
import android.util.Log
import com.nuvio.tv.BuildConfig
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject
import java.security.SecureRandom
import java.util.concurrent.TimeUnit

/** Estado del servicio en esta television. */
sealed interface NovaState {
    data object Checking : NovaState
    data class NeedsPairing(val code: String?, val offline: Boolean) : NovaState
    data class Suspended(val untilMillis: Long) : NovaState
    /** [untilMillis]: fin del saldo de creditos (null = sin limite). */
    data class Active(val untilMillis: Long?, val kidName: String?) : NovaState
}

/**
 * Candado de Nova TV Premium.
 * Pregunta al servidor si esta tele esta enlazada y si el servicio esta activo.
 * Sin enlace o con suspension vigente, la app no deja ver nada.
 */
object NovaGuard {
    private const val TAG = "NovaGuard"
    private const val PREFS = "nova_guard"
    private const val KEY_SECRET = "device_secret"
    private const val KEY_LINKED = "linked"
    private const val KEY_UNTIL = "suspended_until"
    private const val KEY_CODE = "pair_code"
    private const val KEY_CLOCK_OFFSET = "clock_offset"
    private const val KEY_SERVICE_UNTIL = "service_until"
    private const val KEY_KID = "kid_name"

    private const val POLL_ACTIVE_MS = 60_000L
    private const val POLL_PAIRING_MS = 5_000L

    private val _state = MutableStateFlow<NovaState>(NovaState.Checking)
    val state: StateFlow<NovaState> = _state.asStateFlow()

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private var loop: Job? = null
    private lateinit var appContext: Context

    private val http by lazy {
        OkHttpClient.Builder()
            .connectTimeout(10, TimeUnit.SECONDS)
            .readTimeout(10, TimeUnit.SECONDS)
            .build()
    }

    val isConfigured: Boolean
        get() = BuildConfig.NOVA_SUPABASE_URL.isNotBlank() && BuildConfig.NOVA_SUPABASE_ANON_KEY.isNotBlank()

    /** Llamar en onCreate. Arranca la revision periodica. */
    fun start(context: Context) {
        appContext = context.applicationContext
        if (_state.value == NovaState.Checking) _state.value = cachedState()
        if (loop?.isActive == true) return
        loop = scope.launch {
            while (isActive) {
                checkNow()
                expireIfNeeded()
                val wait = if (_state.value is NovaState.NeedsPairing) POLL_PAIRING_MS else POLL_ACTIVE_MS
                delay(wait)
            }
        }
    }

    /** Llamar en onResume para revisar de inmediato. */
    fun refresh() {
        if (!::appContext.isInitialized) return
        scope.launch { checkNow() }
    }

    private fun prefs() = appContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun deviceSecret(): String {
        prefs().getString(KEY_SECRET, null)?.let { return it }
        val bytes = ByteArray(32).also { SecureRandom().nextBytes(it) }
        val secret = bytes.joinToString("") { "%02x".format(it) }
        prefs().edit().putString(KEY_SECRET, secret).apply()
        return secret
    }

    private fun now(): Long = System.currentTimeMillis() + prefs().getLong(KEY_CLOCK_OFFSET, 0L)

    /** Estado guardado, para cuando no hay internet. */
    private fun cachedState(): NovaState {
        val p = prefs()
        val until = p.getLong(KEY_UNTIL, 0L)
        return when {
            !p.getBoolean(KEY_LINKED, false) -> NovaState.NeedsPairing(p.getString(KEY_CODE, null), offline = true)
            until > now() -> NovaState.Suspended(until)
            else -> {
                val service = p.getLong(KEY_SERVICE_UNTIL, -1L)
                when {
                    service == -1L -> NovaState.Active(null, p.getString(KEY_KID, null))
                    service <= now() -> NovaState.Suspended(0L)          // se acabo el saldo
                    else -> NovaState.Active(service, p.getString(KEY_KID, null))
                }
            }
        }
    }

    /** Revisa con el reloj local si el saldo ya se acabo (sin esperar al servidor). */
    fun expireIfNeeded() {
        val s = _state.value
        if (s is NovaState.Active && s.untilMillis != null && s.untilMillis <= now()) {
            _state.value = NovaState.Suspended(0L)
            refresh()
        }
    }

    private suspend fun checkNow() {
        if (!isConfigured) {
            Log.w(TAG, "NOVA_SUPABASE_URL / NOVA_SUPABASE_ANON_KEY sin configurar")
            _state.value = NovaState.NeedsPairing(null, offline = true)
            return
        }
        try {
            val body = JSONObject()
                .put("p_secret", deviceSecret())
                .put("p_model", "${Build.MANUFACTURER} ${Build.MODEL}".trim())
                .toString()
                .toRequestBody("application/json".toMediaType())

            val request = Request.Builder()
                .url(BuildConfig.NOVA_SUPABASE_URL.trimEnd('/') + "/rest/v1/rpc/nova_device_hello")
                .header("apikey", BuildConfig.NOVA_SUPABASE_ANON_KEY)
                .header("Authorization", "Bearer ${BuildConfig.NOVA_SUPABASE_ANON_KEY}")
                .post(body)
                .build()

            http.newCall(request).execute().use { response ->
                val text = response.body?.string().orEmpty()
                if (!response.isSuccessful) error("HTTP ${response.code}: $text")
                apply(JSONObject(text))
            }
        } catch (e: Exception) {
            Log.w(TAG, "Sin respuesta del servidor, uso el estado guardado", e)
            _state.value = cachedState()
        }
    }

    private fun apply(json: JSONObject) {
        val serverTime = json.optLong("server_time_ms", 0L)
        val offset = if (serverTime > 0) serverTime - System.currentTimeMillis() else 0L
        val linked = json.optBoolean("linked", false)
        val code = json.optString("pair_code").takeIf { it.isNotBlank() && it != "null" }
        val suspended = json.optBoolean("suspended", false)
        val until = if (suspended) json.optLong("suspended_until_ms", 0L) else 0L
        val hasKid = !json.isNull("kid_name")
        val kidName = if (hasKid) json.optString("kid_name") else null
        val serviceUntil = if (hasKid && !json.isNull("service_until_ms")) json.optLong("service_until_ms", 0L) else if (hasKid) 0L else -1L

        prefs().edit()
            .putLong(KEY_CLOCK_OFFSET, offset)
            .putBoolean(KEY_LINKED, linked)
            .putLong(KEY_UNTIL, until)
            .putString(KEY_CODE, code)
            .putLong(KEY_SERVICE_UNTIL, serviceUntil)
            .putString(KEY_KID, kidName)
            .apply()

        _state.value = when {
            !linked -> NovaState.NeedsPairing(code, offline = false)
            suspended -> NovaState.Suspended(until)
            else -> NovaState.Active(serviceUntil.takeIf { it > 0 }, kidName)
        }
    }
}
