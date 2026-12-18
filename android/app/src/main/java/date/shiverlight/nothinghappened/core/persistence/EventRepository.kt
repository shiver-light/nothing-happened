package date.shiverlight.nothinghappened.core.persistence

import android.content.Context
import android.util.AtomicFile
import date.shiverlight.nothinghappened.core.model.*
import kotlinx.serialization.json.Json
import java.io.File

class EventRepository(context: Context) {
    private val file = AtomicFile(File(context.filesDir, "events.json"))
    private val json = Json { encodeDefaults = true; explicitNulls = true; ignoreUnknownKeys = true }
    fun load(): List<LifeEvent> {
        if (!file.baseFile.exists()) return emptyList()
        val envelope = json.decodeFromString<EventEnvelope>(file.readFully().decodeToString())
        require(envelope.schemaVersion == 1) { "Unsupported data version" }
        return envelope.events
    }
    fun clearAndVerify() {
        save(emptyList())
        val base = file.baseFile
        for (suffix in listOf(".bak", ".new")) {
            val extra = File(base.path + suffix)
            if (extra.exists() && !extra.delete()) error("Internal backup cleanup failed")
        }
        require(load().isEmpty())
    }
    fun save(events: List<LifeEvent>) {
        val bytes = json.encodeToString(EventEnvelope.serializer(), EventEnvelope(events = events)).encodeToByteArray()
        val stream = file.startWrite()
        try { stream.write(bytes); file.finishWrite(stream) }
        catch (error: Exception) { file.failWrite(stream); throw error }
    }
}
