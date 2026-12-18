package date.shiverlight.nothinghappened.core

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import date.shiverlight.nothinghappened.core.domain.EventRules
import date.shiverlight.nothinghappened.core.model.*
import date.shiverlight.nothinghappened.core.persistence.EventRepository
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.io.File
import java.util.UUID
import kotlinx.serialization.json.Json
import date.shiverlight.nothinghappened.core.domain.EventDayProjection
import date.shiverlight.nothinghappened.core.domain.EmptyChangeText

class EventViewModel(application: Application): AndroidViewModel(application) {
    private val repository = EventRepository(application)
    private var loadFailed = false
    val canRetryLoad: Boolean get() = loadFailed
    private val _events = MutableStateFlow<List<LifeEvent>>(emptyList())
    val events = _events.asStateFlow()
    private val _error = MutableStateFlow<String?>(null)
    val error = _error.asStateFlow()
    init {
        File(application.cacheDir, "shares").listFiles()?.filter { it.lastModified() < System.currentTimeMillis() - 7L * 86400_000 }?.forEach { it.delete() }
        try { _events.value = repository.load() } catch (_: Exception) { loadFailed = true; _error.value = "记录暂时无法读取。请保留应用数据。" } }
    fun retryLoad() { try { _events.value = repository.load(); loadFailed = false; _error.value = null } catch (_: Exception) { _error.value = "记录暂时无法读取。请保留应用数据。" } }
    fun clearError() { _error.value = null }
    data class ImportPreview(val incoming: List<LifeEvent>, val additions: List<LifeEvent>, val duplicates: Int, val conflicts: Int)
    private val transferJson = Json { encodeDefaults = true; explicitNulls = true; ignoreUnknownKeys = false }
    private fun shareFile(name: String, bytes: ByteArray): File {
        val directory = File(getApplication<Application>().cacheDir, "shares").apply { mkdirs() }
        return File(directory, "${UUID.randomUUID()}_$name").apply { writeBytes(bytes) }
    }
    fun exportEvents(selected: List<LifeEvent>? = null): File = shareFile("无事发生.json",
        transferJson.encodeToString(EventEnvelope.serializer(), EventEnvelope(events = selected ?: _events.value)).encodeToByteArray())
    fun exportDay(day: LocalDate): File {
        val zone = ZoneId.systemDefault()
        val lines = mutableListOf("无事发生", "Nothing Happened.", "", day.toString())
        for (event in EventDayProjection.events(_events.value, day)) {
            lines += ""
            val starts = event.startedAt?.let { Instant.parse(it).atZone(zone).toLocalDate() == day } == true
            val ends = event.endedAt?.let { Instant.parse(it).atZone(zone).toLocalDate() == day } == true
            if (starts) { lines += "有事发生"; (event.initialState ?: event.description)?.let(lines::add) }
            else if (!ends && event.changes.none { Instant.parse(it.timestamp).atZone(zone).toLocalDate() == day }) {
                lines += "仍在发生。"; lines += "始于 ${event.displayDate()}"
            }
            event.changes.filter { Instant.parse(it.timestamp).atZone(zone).toLocalDate() == day }.sortedBy { it.timestamp }.forEach {
                lines += Instant.parse(it.timestamp).atZone(zone).toLocalTime().toString()
                lines += EmptyChangeText.display(it)
            }
            if (ends) lines += event.finalState ?: if (event.status == EventStatus.changed) "有些不同了。" else "一切都和之前一样。"
        }
        lines += ""; lines += "无事发生过很多次。"
        return shareFile("无事发生_$day.txt", lines.joinToString("\n\n").encodeToByteArray())
    }
    private fun canonical(event: LifeEvent): LifeEvent = event.copy(
        id = event.id.lowercase(), createdAt = Instant.parse(event.createdAt).toString(),
        updatedAt = Instant.parse(event.updatedAt).toString(),
        startedAt = event.startedAt?.let { Instant.parse(it).toString() },
        endedAt = event.endedAt?.let { Instant.parse(it).toString() },
        changes = event.changes.map { it.copy(id = it.id.lowercase(), timestamp = Instant.parse(it.timestamp).toString(),
            createdAt = Instant.parse(it.createdAt).toString()) })
    fun previewImport(bytes: ByteArray): ImportPreview {
        require(bytes.size <= 20_000_000)
        val envelope = transferJson.decodeFromString<EventEnvelope>(bytes.decodeToString())
        require(envelope.schemaVersion == 1)
        require(envelope.events.map { UUID.fromString(it.id) }.toSet().size == envelope.events.size)
        envelope.events.forEach { event ->
            require(event.changes.map { UUID.fromString(it.id) }.toSet().size == event.changes.size)
            EventRules.validate(event)
        }
        val local = _events.value.associateBy { it.id.lowercase() }
        return ImportPreview(envelope.events, envelope.events.filter { local[it.id.lowercase()] == null },
            envelope.events.count { local[it.id.lowercase()]?.let(::canonical) == canonical(it) },
            envelope.events.count { local[it.id.lowercase()] != null && local[it.id.lowercase()]?.let(::canonical) != canonical(it) })
    }
    fun importEvents(preview: ImportPreview): Boolean = if (preview.additions.isEmpty()) true else commit(_events.value + preview.additions)
    fun eraseEverything(): Boolean {
        if (loadFailed) { _error.value = "记录尚未读取，无法清除。"; return false }
        return try {
            repository.clearAndVerify()
            val shares = File(getApplication<Application>().cacheDir, "shares")
            if (shares.exists() && !shares.deleteRecursively()) error("Share cleanup failed")
            _events.value = emptyList(); _error.value = null
            true
        } catch (_: Exception) { _error.value = "记录或内部副本尚未全部清理。请重试。"; false }
    }
    fun active(): List<LifeEvent> = _events.value.filter { it.status == EventStatus.happening }.sortedBy { it.createdAt }
    fun create(text: String): String? {
        val event = EventRules.realtime(text)
        return if (commit(_events.value + event)) event.id else null
    }
    fun retrospective(initial: String, text: String, final: String, status: EventStatus, occurred: Instant?, precision: TimePrecision): Boolean =
        attempt { _events.value + EventRules.retrospective(initial, text, final, status, occurred, precision) }
    fun change(id: String, text: String): Boolean = update(id) { EventRules.addChange(it, text) }
    fun resolve(id: String, status: EventStatus, final: String): Boolean = update(id) { EventRules.resolve(it, status, final) }
    fun edit(candidate: LifeEvent): Boolean = update(candidate.id) { EventRules.edit(it, candidate) }
    fun delete(id: String): Boolean = if (_events.value.any { it.id == id }) commit(_events.value.filterNot { it.id == id }) else false
    private fun update(id: String, operation: (LifeEvent) -> LifeEvent): Boolean = attempt {
        _events.value.map { if (it.id == id) operation(it) else it }.also { require(_events.value.any { event -> event.id == id }) }
    }
    private fun attempt(candidate: () -> List<LifeEvent>): Boolean = try { commit(candidate()) }
        catch (_: Exception) { _error.value = "这次修改暂时无法完成。请检查时间或状态。"; false }
    private fun commit(candidate: List<LifeEvent>): Boolean {
        if (loadFailed) { _error.value = "记录尚未读取，无法覆盖现有数据。"; return false }
        return try { repository.save(candidate); _events.value = candidate; _error.value = null; true }
        catch (_: Exception) { _error.value = "记录暂时无法保存。请重试。"; false }
    }
}
