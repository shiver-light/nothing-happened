package date.shiverlight.nothinghappened

import date.shiverlight.nothinghappened.core.domain.EventRules
import date.shiverlight.nothinghappened.core.domain.EventDayProjection
import date.shiverlight.nothinghappened.core.domain.EmptyChangeText
import date.shiverlight.nothinghappened.core.model.*
import kotlinx.serialization.json.Json
import date.shiverlight.nothinghappened.visualengine.OrganicMath
import date.shiverlight.nothinghappened.visualengine.outlinePoints
import org.junit.Assert.*
import org.junit.Test
import java.io.File
import java.time.Instant

class EventRulesTest {
    private val start = Instant.parse("2026-12-18T02:00:00Z")
    @Test fun emptyTextAndIndependentEvents() {
        val first = EventRules.realtime("", start, 1)
        val second = EventRules.realtime("another", start, 2)
        assertNull(first.description)
        val changed = EventRules.addChange(first, "", start.plusSeconds(60))
        assertNull(changed.changes.single().content)
        val ended = EventRules.resolve(changed, EventStatus.unchanged, "", start.plusSeconds(120))
        assertEquals(EventStatus.unchanged, ended.status)
        assertEquals(EventStatus.happening, second.status)
        assertThrows(IllegalArgumentException::class.java) { EventRules.resolve(ended, EventStatus.changed, "") }
        assertThrows(IllegalArgumentException::class.java) { EventRules.addChange(ended, "later") }
    }
    @Test fun unknownRetrospectiveNeverInventsDuration() {
        val event = EventRules.retrospective("", "", "", EventStatus.changed, null, TimePrecision.unknown, start, 9)
        assertNull(event.startedAt); assertNull(event.endedAt); assertNull(event.durationSeconds())
    }
    @Test fun invalidTimeAndReopeningAreRejected() {
        val event = EventRules.realtime("", start, 3)
        assertThrows(IllegalArgumentException::class.java) { EventRules.resolve(event, EventStatus.changed, "", start.minusSeconds(1)) }
        val closed = EventRules.resolve(event, EventStatus.changed, "", start.plusSeconds(60))
        assertThrows(IllegalArgumentException::class.java) { EventRules.edit(closed, closed.copy(status = EventStatus.happening)) }
    }
    @Test fun fixedOrganicRadius() {
        val first = outlinePoints(123, 2, 0.0).first()
        assertEquals(63 + 50.03533125344069, first.first, 0.000001)
        assertEquals(63.0, first.second, 0.000001)
    }
    @Test fun organicMathAndTransientEffects() {
        assertEquals(49.0, OrganicMath.radius(0.0, 0, 0.0, active = false), 0.000001)
        assertEquals(49.0, OrganicMath.radius(1.0, 123, 0.0, active = false), 0.000001)
        assertEquals(49.65, OrganicMath.radius(0.0, 0, Math.PI / 1.4, active = false), 0.000001)
        assertEquals(49.0, OrganicMath.radius(0.0, 0, 0.0, reduceMotion = true), 0.000001)
        assertEquals(0.0, OrganicMath.entryTurbulence(0.0), 0.000001)
        assertEquals(1.0, OrganicMath.entryTurbulence(1.2), 0.000001)
        assertEquals(0.0, OrganicMath.settlementDisplacement(1.0, true), 0.000001)
        assertEquals(0.0, OrganicMath.settlementDisplacement(1.0, false), 0.000001)
        assertEquals(3, OrganicMath.radii.size)
        val angle = 123 * 0.01 + 2 * 2.39996
        val base = OrganicMath.radius(angle, 123, 0.0)
        assertEquals(base, OrganicMath.radius(angle, 123, 0.0, rippleElapsed = 0.0, rippleCount = 2), 0.000001)
        assertEquals(base + 3.5, OrganicMath.radius(angle, 123, 0.0, rippleElapsed = 0.8, rippleCount = 2), 0.000001)
        assertEquals(base, OrganicMath.radius(angle, 123, 0.0, rippleElapsed = 1.6, rippleCount = 2), 0.000001)
    }
    @Test fun unknownTimeCannotCarryDates() {
        val event = EventRules.realtime("", start, 1)
        assertThrows(IllegalArgumentException::class.java) { EventRules.validate(event.copy(timePrecision = TimePrecision.unknown)) }
        assertThrows(IllegalArgumentException::class.java) { EventRules.validate(event.copy(timePrecision = TimePrecision.unknown, startedAt = null, endedAt = start.toString())) }
        EventRules.validate(event.copy(timePrecision = TimePrecision.unknown, startedAt = null))
        assertThrows(IllegalArgumentException::class.java) { EventRules.validate(event.copy(startedAt = null)) }
    }
    @Test fun crossDayProjectionAndEmptyText() {
        val start = Instant.parse("2026-12-16T23:18:00Z")
        val changedAt = Instant.parse("2026-12-18T14:32:00Z")
        val end = Instant.parse("2026-12-19T09:15:00Z")
        val initial = EventRules.realtime("private", start, 9)
        val changed = EventRules.addChange(initial, "", changedAt)
        val event = EventRules.resolve(changed, EventStatus.unchanged, "", end)
        val days = (16..19).map { java.time.LocalDate.of(2026, 12, it) }
        assertEquals(listOf(EventDayProjection.Mark.activity, EventDayProjection.Mark.continuation,
            EventDayProjection.Mark.activity, EventDayProjection.Mark.activity),
            days.map { EventDayProjection.mark(event, it, java.time.LocalDate.of(2026, 12, 19), java.time.ZoneOffset.UTC) })
        assertEquals(1, EventDayProjection.gapDays(days[0], days[2]))
        assertEquals("其间，七天无事发生。", EventDayProjection.gapText(7))
        val blank = EventChange(id = "00000000-0000-0000-0000-000000000001", timestamp = start.toString())
        assertEquals("微澜", EmptyChangeText.display(blank))
        assertNull(blank.content)
    }
    @Test fun sharedFixtureDecodesWithStableSeed() {
        val file = File("../../shared/fixtures/events.json")
        val data = Json { ignoreUnknownKeys = true }.decodeFromString<EventEnvelope>(file.readText())
        assertEquals(1, data.schemaVersion)
        assertEquals(38291, data.events.first().visualSeed)
        assertEquals("2026-12-17", data.events.last().displayDate().toString())
    }
}
