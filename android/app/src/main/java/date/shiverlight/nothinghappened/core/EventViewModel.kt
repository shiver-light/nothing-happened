package date.shiverlight.nothinghappened.core

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import date.shiverlight.nothinghappened.core.domain.EventRules
import date.shiverlight.nothinghappened.core.model.*
import date.shiverlight.nothinghappened.core.persistence.EventRepository
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.time.Instant

class EventViewModel(application: Application): AndroidViewModel(application) {
    private val repository = EventRepository(application)
    private var loadFailed = false
    val canRetryLoad: Boolean get() = loadFailed
    private val _events = MutableStateFlow<List<LifeEvent>>(emptyList())
    val events = _events.asStateFlow()
    private val _error = MutableStateFlow<String?>(null)
    val error = _error.asStateFlow()
    init { try { _events.value = repository.load() } catch (_: Exception) { loadFailed = true; _error.value = "记录暂时无法读取。请保留应用数据。" } }
    fun retryLoad() { try { _events.value = repository.load(); loadFailed = false; _error.value = null } catch (_: Exception) { _error.value = "记录暂时无法读取。请保留应用数据。" } }
    fun clearError() { _error.value = null }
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
