package com.gektus.clashx.common

import android.content.Context
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile

object SavedParams {
    private const val PARAMS_FILE = "gektusclashx_always_on.json"
    private const val ACTIVE_FILE = "gektusclashx_vpn_active"
    private const val NOTIF_TITLE_FILE = "gektusclashx_notif_title"
    private const val START_TIME_FILE = "gektusclashx_start_time"
    private const val CRASHLYTICS_OPTOUT_FILE = "gektusclashx_crashlytics_optout"

    private val paramsFile by lazy { File(GlobalState.application.filesDir, PARAMS_FILE) }
    private val activeFile by lazy { File(GlobalState.application.filesDir, ACTIVE_FILE) }
    private val notifTitleFile by lazy { File(GlobalState.application.filesDir, NOTIF_TITLE_FILE) }
    private val startTimeFile by lazy { File(GlobalState.application.filesDir, START_TIME_FILE) }
    private val crashlyticsOptOutFile by lazy { File(GlobalState.application.filesDir, CRASHLYTICS_OPTOUT_FILE) }

    private val compatibilityErrorFile by lazy { File(GlobalState.application.filesDir, "gektusclashx_core_compatibility_error") }

    fun saveCoreCompatibilityError(error: String) {
        runCatching { writeAtomic(compatibilityErrorFile, error) }
            .onFailure { GlobalState.log("saveCoreCompatibilityError failed: ${it.message}") }
    }

    fun takeCoreCompatibilityError(): String? {
        val text = runCatching { compatibilityErrorFile.readText() }.getOrNull()
        runCatching { compatibilityErrorFile.delete() }
        return text?.takeIf { it.startsWith("gektusclashx-core-compatibility:") }
    }

    data class QuickStartParams(val init: String, val setup: String, val state: String) {
        fun matchesOperation(id: String, profileId: String): Boolean = runCatching {
            val params = JsonParser.parseString(setup).asJsonObject
            id.isNotEmpty() && profileId.isNotEmpty() &&
                params.get("operation-id")?.asString == id &&
                params.get("profile-id")?.asString == profileId
        }.getOrDefault(false)

        private fun matchingSetup(profileId: String, key: String): JsonObject? {
            if (profileId.isEmpty() || key.isEmpty()) return null
            val params = JsonParser.parseString(setup).asJsonObject
            val currentKey = params.get("snapshot-key") ?: params.get("operation-id")
            if (params.get("profile-id")?.asString != profileId || currentKey?.asString != key) return null
            return params
        }

        fun withRoutingMode(profileId: String, key: String, mode: String): QuickStartParams? {
            if (mode !in setOf("global", "rule", "direct")) return null
            val params = matchingSetup(profileId, key) ?: return null
            val config = params.getAsJsonObject("config") ?: return null
            config.addProperty("mode", mode)
            return copy(setup = params.toString())
        }

        fun withProxySelection(profileId: String, key: String, group: String, selected: String): QuickStartParams? {
            if (group.isEmpty()) return null
            val params = matchingSetup(profileId, key) ?: return null
            val picks = params.get("selected-map")?.takeIf { it.isJsonObject }?.asJsonObject ?: JsonObject().also {
                params.add("selected-map", it)
            }
            picks.addProperty(group, selected)
            return copy(setup = params.toString())
        }

        fun withAccessControl(accessControl: JsonObject): QuickStartParams {
            val root = JsonParser.parseString(state.ifBlank { "{}" }).asJsonObject
            val vpn = root.get("vpn-props")?.takeIf { it.isJsonObject }?.asJsonObject ?: JsonObject().also {
                root.add("vpn-props", it)
            }
            vpn.add("accessControl", accessControl)
            return copy(state = root.toString())
        }

        fun restoreAccessControl(readPreferences: () -> JsonObject?): QuickStartParams {
            val root = JsonParser.parseString(state.ifBlank { "{}" }).asJsonObject
            val saved = root.get("vpn-props")?.takeIf { it.isJsonObject }?.asJsonObject
                ?.get("accessControl")?.takeIf { it.isJsonObject }?.asJsonObject
            if (saved?.hasEnableFlag() == true) return this
            val preferred = readPreferences()?.takeIf { it.hasEnableFlag() } ?: return this
            return withAccessControl(preferred)
        }

        private fun JsonObject.hasEnableFlag(): Boolean =
            get("enable")?.let { it.isJsonPrimitive && it.asJsonPrimitive.isBoolean } == true
    }

    fun readLegacyAccessControl(): JsonObject? = runCatching {
        // The Dart Preferences class uses the legacy shared_preferences API.
        val config = GlobalState.application
            .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getString("flutter.config", null) ?: return null
        JsonParser.parseString(config).asJsonObject
            .getAsJsonObject("vpnProps").getAsJsonObject("accessControl")
    }.getOrNull()

    fun saveQuickStartParams(initParams: String, setupParams: String, stateParams: String): Boolean =
        runCatching {
            withParamsWriteLock { saveQuickStartParams(QuickStartParams(initParams, setupParams, stateParams)) }
        }.onFailure { GlobalState.log("saveQuickStartParams failed") }.isSuccess

    fun updateQuickStartAccessControl(accessControl: String) {
        runCatching {
            withParamsWriteLock {
                if (!paramsFile.exists()) return@withParamsWriteLock
                val saved = JSONObject(paramsFile.readText())
                val snapshot = QuickStartParams(saved.getString("init"), saved.getString("setup"), saved.optString("state"))
                saveQuickStartParams(snapshot.withAccessControl(JsonParser.parseString(accessControl).asJsonObject))
            }
        }.onFailure { GlobalState.log("updateQuickStartAccessControl error: ${it.message}") }
    }

    private fun saveQuickStartParams(params: QuickStartParams) {
        val json = JSONObject().apply {
            put("init", params.init)
            put("setup", params.setup)
            put("state", params.state)
        }
        writeAtomic(paramsFile, json.toString())
    }

    @Synchronized
    private fun withParamsWriteLock(block: () -> Unit) {
        val lockFile = File(paramsFile.parentFile, "${PARAMS_FILE}.lock")
        RandomAccessFile(lockFile, "rw").use { file ->
            file.channel.lock().use { block() }
        }
    }

    fun saveProxySelection(profileId: String, key: String, group: String, selected: String): Boolean =
        updateSnapshot { it.withProxySelection(profileId, key, group, selected) }

    fun saveRoutingMode(profileId: String, key: String, mode: String): Boolean =
        updateSnapshot { it.withRoutingMode(profileId, key, mode) }

    private fun updateSnapshot(update: (QuickStartParams) -> QuickStartParams?): Boolean =
        runCatching {
            var saved = false
            withParamsWriteLock {
                val json = JSONObject(paramsFile.readText())
                val current = QuickStartParams(json.getString("init"), json.getString("setup"), json.getString("state"))
                update(current)?.let {
                    saveQuickStartParams(it)
                    saved = true
                }
            }
            saved
        }.getOrDefault(false)

    fun hasSavedOperation(id: String, profileId: String): Boolean? {
        if (!paramsFile.exists()) return false
        return runCatching {
            val json = JSONObject(paramsFile.readText())
            QuickStartParams(json.getString("init"), json.getString("setup"), json.getString("state"))
                .matchesOperation(id, profileId)
        }.getOrNull()
    }

    fun loadQuickStartParams(): QuickStartParams? {
        if (!paramsFile.exists()) return null
        val text = runCatching { paramsFile.readText() }.getOrNull()
        if (text.isNullOrBlank()) {
            GlobalState.log("loadQuickStartParams: file empty or unreadable, clearing")
            runCatching { paramsFile.delete() }
            setVpnActive(false)
            return null
        }
        return runCatching {
            val json = JSONObject(text)
            val init = json.optString("init", "")
            val setup = json.optString("setup", "")
            val state = json.optString("state", "")
            if (init.isBlank() || setup.isBlank()) {
                setVpnActive(false)
                null
            } else QuickStartParams(init, setup, state)
        }.getOrElse {
            GlobalState.log("loadQuickStartParams error: ${it.message}")
            setVpnActive(false)
            null
        }
    }

    fun setVpnActive(active: Boolean) {
        runCatching {
            if (active) {
                activeFile.writeText("1")
            } else {
                activeFile.delete()
                clearStartTime()
            }
        }.onFailure { GlobalState.log("setVpnActive($active) error: ${it.message}") }
    }

    fun isVpnActive(): Boolean = activeFile.exists()

    // Marker file encodes opt-OUT so that a fresh install (no data at all)
    // means "enabled" — the default is on.
    fun setCrashlyticsEnabled(enable: Boolean) {
        runCatching {
            if (enable) {
                crashlyticsOptOutFile.delete()
            } else {
                crashlyticsOptOutFile.writeText("1")
            }
        }.onFailure { GlobalState.log("setCrashlyticsEnabled($enable) error: ${it.message}") }
    }

    fun isCrashlyticsEnabled(): Boolean = !crashlyticsOptOutFile.exists()

    // Persisted tunnel start timestamp (epoch ms). Lets a freshly-restarted UI process
    // recover the real uptime — and confirm the tunnel is up — when the AIDL runtime
    // probe isn't ready yet, instead of reading 0 and stopping the live VPN.
    fun setStartTime(ms: Long) {
        runCatching { writeAtomic(startTimeFile, ms.toString()) }
            .onFailure { GlobalState.log("setStartTime error: ${it.message}") }
    }

    fun getStartTime(): Long? =
        runCatching { startTimeFile.readText().trim().toLongOrNull() }.getOrNull()

    fun clearStartTime() {
        runCatching { if (startTimeFile.exists()) startTimeFile.delete() }
            .onFailure { GlobalState.log("clearStartTime error: ${it.message}") }
    }

    fun saveNotificationTitle(title: String) {
        runCatching { writeAtomic(notifTitleFile, title) }
            .onFailure { GlobalState.log("saveNotificationTitle error: ${it.message}") }
    }

    // ifBlank as well: an existing-but-empty file reads back "" without throwing,
    // which would render a blank notification title.
    fun loadNotificationTitle(): String =
        runCatching { notifTitleFile.readText().trim() }.getOrDefault("").ifBlank { "GektusClashX" }

    private fun writeAtomic(target: File, content: String) {
        // Other markers can be written from both processes. Unique temp files
        // prevent writers from racing before the atomic rename.
        val tmp = File(target.parentFile, "${target.name}.${java.util.UUID.randomUUID()}.tmp")
        try {
            FileOutputStream(tmp).use {
                it.write(content.toByteArray(Charsets.UTF_8))
                it.fd.sync()
            }
            check(tmp.renameTo(target)) { "atomic rename to ${target.name} failed" }
        } finally {
            tmp.delete()
        }
    }
}
