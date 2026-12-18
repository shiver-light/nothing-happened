package date.shiverlight.nothinghappened

import date.shiverlight.nothinghappened.core.domain.EventRules
import date.shiverlight.nothinghappened.core.model.*
import kotlinx.serialization.json.Json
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
        assertEquals(63 + 50.15916380783705, first.first, 0.000001)
        assertEquals(63.0, first.second, 0.000001)
    }
    @Test fun sharedFixtureDecodesWithStableSeed() {
        val file = File("../../shared/fixtures/events.json")
        val data = Json { ignoreUnknownKeys = true }.decodeFromString<EventEnvelope>(file.readText())
        assertEquals(1, data.schemaVersion)
        assertEquals(38291, data.events.first().visualSeed)
        assertEquals("2026-12-17", data.events.last().displayDate().toString())
    }
}
