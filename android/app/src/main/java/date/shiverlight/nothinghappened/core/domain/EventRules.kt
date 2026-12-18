package date.shiverlight.nothinghappened.core.domain

import date.shiverlight.nothinghappened.core.model.*
import java.time.Instant
import java.time.ZoneId
import kotlin.random.Random

object EventRules {
    fun realtime(text: String, now: Instant = Instant.now(), seed: Int = Random.nextInt(1, 100_000)) = LifeEvent(
        createdAt = now.toString(), startedAt = now.toString(), description = text.optionalText(), visualSeed = seed
    )
    fun retrospective(initial: String, text: String, final: String, status: EventStatus,
                      occurred: Instant?, precision: TimePrecision, now: Instant = Instant.now(), seed: Int = Random.nextInt(1, 100_000)): LifeEvent {
        require(status != EventStatus.happening)
        require((precision == TimePrecision.unknown) == (occurred == null))
        return LifeEvent(createdAt = now.toString(), startedAt = occurred?.toString(), timePrecision = precision,
            localDate = if (precision == TimePrecision.dateOnly) occurred?.atZone(ZoneId.systemDefault())?.toLocalDate()?.toString() else null,
            initialState = initial.optionalText(), description = text.optionalText(), finalState = final.optionalText(),
            status = status, captureMode = CaptureMode.retrospective, visualSeed = seed).also(::validate)
    }
    fun addChange(event: LifeEvent, text: String, now: Instant = Instant.now()): LifeEvent {
        require(event.status == EventStatus.happening)
        return event.copy(changes = event.changes + EventChange(timestamp = now.toString(), content = text.optionalText()), updatedAt = now.toString())
    }
    fun resolve(event: LifeEvent, status: EventStatus, final: String, now: Instant = Instant.now()): LifeEvent {
        require(event.status == EventStatus.happening && status != EventStatus.happening)
        require(event.startedAt == null || !now.isBefore(Instant.parse(event.startedAt)))
        return event.copy(status = status, endedAt = now.toString(), finalState = final.optionalText(), updatedAt = now.toString()).also(::validate)
    }
    fun edit(original: LifeEvent, candidate: LifeEvent, now: Instant = Instant.now()): LifeEvent {
        require(original.id == candidate.id && original.visualSeed == candidate.visualSeed && original.changes == candidate.changes)
        require(original.captureMode == candidate.captureMode)
        require(original.status == EventStatus.happening || candidate.status != EventStatus.happening)
        val updated = candidate.copy(updatedAt = now.toString(), endedAt = when {
            candidate.status == EventStatus.happening -> null
            original.status == EventStatus.happening && candidate.captureMode == CaptureMode.realtime && candidate.endedAt == null -> now.toString()
            else -> candidate.endedAt
        })
        validate(updated)
        return updated
    }
    fun validate(event: LifeEvent) {
        require(event.status != EventStatus.happening || event.endedAt == null)
        require(event.timePrecision != TimePrecision.unknown || (event.startedAt == null && event.endedAt == null && event.localDate == null))
        require(event.timePrecision == TimePrecision.unknown || event.startedAt != null)
        require(event.timePrecision != TimePrecision.dateOnly || event.localDate != null)
        require(event.timePrecision == TimePrecision.dateOnly || event.localDate == null)
        require(event.captureMode != CaptureMode.retrospective || event.status != EventStatus.happening)
        if (event.startedAt != null && event.endedAt != null) require(!Instant.parse(event.endedAt).isBefore(Instant.parse(event.startedAt)))
    }
}
