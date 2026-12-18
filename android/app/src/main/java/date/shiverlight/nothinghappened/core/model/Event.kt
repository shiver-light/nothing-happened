package date.shiverlight.nothinghappened.core.model

import kotlinx.serialization.Serializable
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.UUID

@Serializable enum class EventStatus { happening, unchanged, changed }
@Serializable enum class CaptureMode { realtime, retrospective }
@Serializable enum class TimePrecision { exact, approximate, dateOnly, unknown }

@Serializable data class EventChange(
    val id: String = UUID.randomUUID().toString(),
    val timestamp: String,
    val content: String? = null,
    val createdAt: String = timestamp
)

@Serializable data class LifeEvent(
    val id: String = UUID.randomUUID().toString(),
    val createdAt: String,
    val updatedAt: String = createdAt,
    val startedAt: String? = null,
    val endedAt: String? = null,
    val timePrecision: TimePrecision = TimePrecision.exact,
    val localDate: String? = null,
    val initialState: String? = null,
    val description: String? = null,
    val finalState: String? = null,
    val status: EventStatus = EventStatus.happening,
    val captureMode: CaptureMode = CaptureMode.realtime,
    val visualSeed: Int,
    val changes: List<EventChange> = emptyList()
) {
    fun displayDate(): LocalDate = if (timePrecision == TimePrecision.dateOnly && localDate != null) LocalDate.parse(localDate) else startedAt?.let { Instant.parse(it).atZone(ZoneId.systemDefault()).toLocalDate() }
        ?: Instant.parse(createdAt).atZone(ZoneId.systemDefault()).toLocalDate()
    fun durationSeconds(): Long? = if (timePrecision == TimePrecision.exact && startedAt != null && endedAt != null)
        (Instant.parse(endedAt).epochSecond - Instant.parse(startedAt).epochSecond).takeIf { it >= 0 } else null
}

@Serializable data class EventEnvelope(val schemaVersion: Int = 1, val events: List<LifeEvent> = emptyList())
fun String?.optionalText(): String? = this?.trim()?.takeIf { it.isNotEmpty() }
