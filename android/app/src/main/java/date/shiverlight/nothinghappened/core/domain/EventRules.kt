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
        event.localDate?.let(java.time.LocalDate::parse)
        Instant.parse(event.createdAt); Instant.parse(event.updatedAt)
        event.startedAt?.let(Instant::parse); event.endedAt?.let(Instant::parse)
        event.changes.forEach { Instant.parse(it.timestamp); Instant.parse(it.createdAt) }
        require(event.captureMode != CaptureMode.retrospective || event.status != EventStatus.happening)
        if (event.startedAt != null && event.endedAt != null) require(!Instant.parse(event.endedAt).isBefore(Instant.parse(event.startedAt)))
    }
}

object EmptyChangeText {
    val words = listOf("一瞬间", "片刻", "须臾", "此刻", "刹那", "一晃", "转瞬", "一眨眼", "这一刻", "忽然", "微澜", "一次呼吸")
    fun display(change: EventChange): String {
        val content = change.content?.trim()
        if (!content.isNullOrEmpty()) return content
        var hash = 2166136261L
        for (byte in change.id.lowercase().encodeToByteArray()) hash = ((hash xor (byte.toLong() and 255)) * 16777619L) and 0xffffffffL
        return words[(hash % words.size).toInt()]
    }
}

object EventDayProjection {
    enum class Mark { activity, continuation }
    fun mark(event: LifeEvent, day: java.time.LocalDate, today: java.time.LocalDate = java.time.LocalDate.now(), zone: ZoneId = ZoneId.systemDefault()): Mark? {
        if (event.timePrecision == TimePrecision.unknown || day.isAfter(today) || event.startedAt == null) return null
        val first = if (event.timePrecision == TimePrecision.dateOnly && event.localDate != null) java.time.LocalDate.parse(event.localDate)
            else Instant.parse(event.startedAt).atZone(zone).toLocalDate()
        val last = event.endedAt?.let { Instant.parse(it).atZone(zone).toLocalDate() }
            ?: if (event.status == EventStatus.happening) today else first
        if (day.isBefore(first) || day.isAfter(last)) return null
        if (day == first || event.endedAt?.let { Instant.parse(it).atZone(zone).toLocalDate() == day } == true ||
            event.changes.any { Instant.parse(it.timestamp).atZone(zone).toLocalDate() == day }) return Mark.activity
        return Mark.continuation
    }
    fun events(events: List<LifeEvent>, day: java.time.LocalDate, today: java.time.LocalDate = java.time.LocalDate.now()): List<LifeEvent> =
        events.filter { mark(it, day, today) != null }
    fun gapDays(earlier: java.time.LocalDate, later: java.time.LocalDate): Int =
        (java.time.temporal.ChronoUnit.DAYS.between(earlier, later) - 1).coerceAtLeast(0).toInt()
    fun gapText(days: Int): String? {
        if (days <= 0) return null
        val names = listOf("", "一", "两", "三", "四", "五", "六", "七", "八", "九", "十")
        val number = if (days <= 10) names[days] else if (days < 20) "十" + (if (days % 10 == 0) "" else names[days % 10]) else days.toString()
        return "其间，${number}天无事发生。"
    }
}
