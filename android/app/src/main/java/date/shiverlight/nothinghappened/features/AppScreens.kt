package date.shiverlight.nothinghappened.features

import android.app.DatePickerDialog
import android.app.TimePickerDialog
import android.os.Build
import android.view.HapticFeedbackConstants
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.*
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import date.shiverlight.nothinghappened.core.EventViewModel
import date.shiverlight.nothinghappened.core.model.*
import date.shiverlight.nothinghappened.designsystem.*
import date.shiverlight.nothinghappened.visualengine.OrganicCircle
import date.shiverlight.nothinghappened.visualengine.OrganicMath
import date.shiverlight.nothinghappened.visualengine.CircleRipple
import java.time.*
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit
import java.util.Locale

private fun dateLabel(date: LocalDate) = date.format(DateTimeFormatter.ofPattern("yyyy年M月d日"))
private fun timeLabel(iso: String) = Instant.parse(iso).atZone(ZoneId.systemDefault()).format(DateTimeFormatter.ofPattern("HH:mm"))
private fun elapsed(event: LifeEvent, now: Instant = Instant.now()): String {
    val start = event.startedAt ?: return ""
    val minutes = ChronoUnit.MINUTES.between(Instant.parse(start), now).coerceAtLeast(0)
    return when { minutes < 1 -> "刚刚"; minutes < 60 -> "$minutes 分钟"; minutes < 1440 -> "${minutes / 60} 小时"; else -> "${minutes / 1440} 天" }
}
private fun duration(seconds: Long) = when {
    seconds < 60 -> "不足 1 分钟"
    seconds < 3600 -> "${seconds / 60} 分钟"
    seconds < 86400 -> "${seconds / 3600} 小时"
    else -> "${seconds / 86400} 天"
}

@Composable fun AppScreens(vm: EventViewModel) {
    val events by vm.events.collectAsStateWithLifecycle()
    val error by vm.error.collectAsStateWithLifecycle()
    var page by rememberSaveable { mutableStateOf("home") }
    var selectedId by rememberSaveable { mutableStateOf("") }
    var activeId by rememberSaveable { mutableStateOf("") }
    var settlement by remember { mutableStateOf<Pair<Int, Boolean>?>(null) }
    var entryStarts by remember { mutableStateOf<Map<String, Long>>(emptyMap()) }
    var ripples by remember { mutableStateOf<Map<String, CircleRipple>>(emptyMap()) }
    var pendingRipple by remember { mutableStateOf<Pair<String, Int>?>(null) }
    LaunchedEffect(page, pendingRipple) {
        val signal = pendingRipple
        if (page == "happening" && signal != null) {
            withFrameNanos { }
            ripples = ripples + (signal.first to CircleRipple(System.nanoTime(), signal.second))
            pendingRipple = null
        }
    }
    val active = events.filter { it.status == EventStatus.happening }.sortedBy { it.createdAt }
    val selected = events.find { it.id == selectedId }
    val homeSelected = active.find { it.id == activeId } ?: active.lastOrNull()
    LaunchedEffect(active.map { it.id }) { activeId = homeSelected?.id ?: "" }
    fun back() { page = when (page) { "detail" -> "history"; "create", "history", "settings", "happening" -> "home"; "resolve", "change" -> "happening"; "edit" -> "detail"; "retrospective" -> "create"; else -> "home" } }
    BackHandler(page != "home") { back() }
    if (error != null) AlertDialog(onDismissRequest = vm::clearError, title = { Text("请稍后重试", fontFamily = Serif) },
        text = { Text(error ?: "", fontFamily = Serif) }, confirmButton = { if (vm.canRetryLoad) TextButton(onClick = vm::retryLoad) { Text("重新读取") }; TextButton(onClick = vm::clearError) { Text("好") } },
        containerColor = Paper.background, shape = RectangleShape)
    when (page) {
        "home" -> HomeScreen(active, homeSelected?.id, entryStarts, ripples, onSelect = { activeId = it }, create = { page = "create" },
            open = { selectedId = it; page = "happening" }, history = { page = "history" }, settings = { page = "settings" },
            retrospective = { page = "retrospective" }, resolve = { selectedId = it; page = "resolve" },
            quickCreate = { vm.create("")?.let { activeId = it; entryStarts = entryStarts + (it to System.nanoTime()) } })
        "create" -> InputScreen("有事发生", "Something happened.", "有什么事情发生了？", "让它发生", back = ::back,
            secondary = "已经过去了" to { page = "retrospective" }, save = { vm.create(it)?.let { id -> activeId = id; entryStarts = entryStarts + (id to System.nanoTime()); page = "home"; true } ?: false })
        "retrospective" -> RetrospectiveScreen(back = ::back) { initial, text, final, status, date, precision ->
            if (vm.retrospective(initial, text, final, status, date, precision)) page = "home"
        }
        "happening" -> if (selected != null) HappeningScreen(selected, entryStarts, ripples, back = ::back,
            change = { page = "change" }, resolve = { page = "resolve" }) else LaunchedEffect(selectedId) { page = "home" }
        "change" -> InputScreen("继续记录", "A moment in between.", "此刻发生了什么？（可留空）", "记下此刻", back = ::back,
            save = { if (vm.change(selectedId, it)) { pendingRipple = selectedId to (vm.events.value.find { event -> event.id == selectedId }?.changes?.size ?: 0); page = "happening"; true } else false })
        "resolve" -> ResolveScreen(back = ::back) { status, final ->
            val wasLast = active.size == 1
            val seed = selected?.visualSeed
            if (vm.resolve(selectedId, status, final)) {
                val index = active.indexOfFirst { it.id == selectedId }
                if (activeId == selectedId) activeId = active.getOrNull(index + 1)?.id ?: active.getOrNull(index - 1)?.id ?: ""
                page = "home"
                if (wasLast && seed != null) settlement = seed to (status == EventStatus.changed)
            }
        }
        "history" -> HistoryScreen(events, back = ::back, open = { selectedId = it; page = "detail" })
        "detail" -> if (selected != null) DetailScreen(selected, back = ::back, edit = { page = "edit" }, delete = {
            if (vm.delete(selectedId)) {
                val index = active.indexOfFirst { it.id == selectedId }
                if (activeId == selectedId) activeId = active.getOrNull(index + 1)?.id ?: active.getOrNull(index - 1)?.id ?: ""
                page = "history"
            }
        }) else LaunchedEffect(selectedId) { page = "history" }
        "edit" -> if (selected != null) EditScreen(selected, back = ::back) { if (vm.edit(it)) page = "detail" }
        "settings" -> SettingsScreen(back = ::back)
    }
    if (settlement != null) {
        val value = settlement!!
        LaunchedEffect(value) { kotlinx.coroutines.delay(2400); settlement = null }
        SettlementOverlay(value.first, value.second)
    }
}

@Composable private fun PageFrame(title: String, subtitle: String? = null, back: (() -> Unit)? = null,
                                  content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.fillMaxSize().background(Paper.background).windowInsetsPadding(WindowInsets.safeDrawing).padding(30.dp)) {
        if (back != null) Text("‹ 返回", Modifier.clickable(onClick = back).padding(bottom = 24.dp), fontFamily = Serif, fontSize = 14.sp)
        Text(title, fontFamily = Serif, fontSize = 27.sp, color = Paper.ink)
        if (subtitle != null) Text(subtitle, Modifier.padding(top = 8.dp, bottom = 18.dp), fontFamily = Serif, fontStyle = FontStyle.Italic, fontSize = 15.sp, color = Paper.muted)
        content()
    }
}
@Composable private fun QuietText(text: String, size: Int = 16, color: Color = Paper.ink, modifier: Modifier = Modifier) {
    Text(text, modifier, color = color, fontFamily = Serif, fontSize = size.sp)
}
@Composable private fun Rule() { Spacer(Modifier.height(1.dp).fillMaxWidth().background(Paper.divider)) }

@OptIn(ExperimentalFoundationApi::class)
@Composable private fun HomeScreen(active: List<LifeEvent>, selectedId: String?, entryStarts: Map<String, Long>, ripples: Map<String, CircleRipple>, onSelect: (String) -> Unit,
                                  create: () -> Unit, open: (String) -> Unit, history: () -> Unit,
                                  settings: () -> Unit, retrospective: () -> Unit, resolve: (String) -> Unit,
                                  quickCreate: () -> Unit) {
    val index = active.indexOfFirst { it.id == selectedId }.coerceAtLeast(0)
    val current = active.getOrNull(index)
    val haptic = LocalHapticFeedback.current
    fun switchTo(next: Int) {
        val target = active.getOrNull(next) ?: return
        if (target.id != current?.id) { onSelect(target.id); haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove) }
    }
    var menu by remember { mutableStateOf(false) }
    var drag by remember { mutableFloatStateOf(0f) }
    Column(Modifier.fillMaxSize().background(Paper.background).windowInsetsPadding(WindowInsets.safeDrawing)
        .padding(horizontal = 30.dp, vertical = 20.dp)
        .pointerInput(active.size, index) { detectHorizontalDragGestures(onHorizontalDrag = { _, amount -> drag += amount }, onDragEnd = {
            if (drag < -70 && active.isEmpty()) history()
            else if (drag < -40 && active.size > 1) switchTo(index + 1)
            else if (drag > 40 && active.size > 1) switchTo(index - 1)
            drag = 0f
        }) }) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.Top) {
            Column { QuietText(dateLabel(LocalDate.now()), 12, Paper.muted); QuietText(LocalDate.now().dayOfWeek.getDisplayName(java.time.format.TextStyle.FULL, Locale.getDefault()), 12, Paper.muted) }
            Box {
                QuietText("···", 25, modifier = Modifier.clickable { menu = true }.padding(horizontal = 12.dp))
                DropdownMenu(menu, onDismissRequest = { menu = false }, modifier = Modifier.background(Paper.background)) {
                    DropdownMenuItem(text = { QuietText("证据 · Evidence") }, onClick = { menu = false; history() })
                    DropdownMenuItem(text = { QuietText("事后记录") }, onClick = { menu = false; retrospective() })
                    DropdownMenuItem(text = { QuietText("设置") }, onClick = { menu = false; settings() })
                }
            }
        }
        Spacer(Modifier.weight(1f))
        Column(Modifier.fillMaxWidth().combinedClickable(
            onClick = { if (current == null) create() else open(current.id) },
            onLongClick = { if (current == null) quickCreate() }
        ).pointerInput(current?.id) { if (current != null) detectTransformGestures { _, _, zoom, _ -> if (zoom < 0.72f) resolve(current.id) } }, horizontalAlignment = Alignment.CenterHorizontally) {
            val outlines = if (current == null) emptyList() else listOf(current) + active.filter { it.id != current.id }.take(2)
            OrganicCircle(outlines.map { it.visualSeed }, outlines.map { it.id }, entryStarts, ripples)
            Spacer(Modifier.height(19.dp))
            QuietText(if (current == null) "无 事 发 生" else "正 在 发 生", 27)
            Spacer(Modifier.height(16.dp))
            Text(if (current == null) "Nothing happened." else "Happening.", fontFamily = Serif,
                fontStyle = FontStyle.Italic, fontSize = 15.sp, color = Paper.muted)
            if (current != null) {
                var minute by remember(current.id) { mutableLongStateOf(0L) }
                LaunchedEffect(current.id) { while (true) { minute = System.currentTimeMillis() / 60_000; kotlinx.coroutines.delay(30_000) } }
                QuietText(elapsed(current, Instant.ofEpochMilli(minute * 60_000)), 12, Paper.faint, Modifier.padding(top = 15.dp))
                if (active.size > 1) {
                    val description = current.description?.trim()?.replace(Regex("\\s+"), " ").orEmpty()
                    val label = if (description.isNotEmpty()) description.take(18) + if (description.length > 18) "…" else "" else
                        current.startedAt?.let { Instant.parse(it).atZone(ZoneId.systemDefault()).format(DateTimeFormatter.ofPattern("M月d日 HH:mm 开始")) } ?: "时间不确定"
                    QuietText(label, 14, Paper.muted, Modifier.padding(top = 16.dp))
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        QuietText("‹", 16, Paper.faint, Modifier.clickable(enabled = index > 0) { switchTo(index - 1) }.padding(14.dp))
                        QuietText("${index + 1} / ${active.size}", 11, Paper.faint)
                        QuietText("›", 16, Paper.faint, Modifier.clickable(enabled = index < active.lastIndex) { switchTo(index + 1) }.padding(14.dp))
                    }
                }
            }
        }
        Spacer(Modifier.weight(1f))
        if (current == null) {
            Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                QuietText("轻触以扰动", 13, Paper.muted, Modifier.clickable(onClick = create))
            }

        } else {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                QuietText("继续记录", 15, modifier = Modifier.clickable { open(current.id) })
                QuietText("归于平静", 15, modifier = Modifier.clickable { resolve(current.id) })
            }
            QuietText("＋ 另起一事", 12, Paper.muted, Modifier.align(Alignment.CenterHorizontally).clickable(onClick = create).padding(top = 25.dp))
        }
    }
}

@Composable private fun InputScreen(title: String, subtitle: String, placeholder: String, action: String,
                                    back: () -> Unit, secondary: Pair<String, () -> Unit>? = null, save: (String) -> Boolean) {
    var text by rememberSaveable(title) { mutableStateOf("") }
    var submitting by remember { mutableStateOf(false) }
    PageFrame(title, subtitle, back) {
        Box(Modifier.weight(1f).fillMaxWidth()) {
            if (text.isEmpty()) QuietText(placeholder, 17, Paper.faint, Modifier.padding(top = 8.dp))
            BasicTextField(text, onValueChange = { text = it }, modifier = Modifier.fillMaxSize(), textStyle = androidx.compose.ui.text.TextStyle(fontFamily = Serif, fontSize = 17.sp, color = Paper.ink))
        }
        QuietButton(action, { if (!submitting) { submitting = true; submitting = save(text) } })
        if (secondary != null) QuietText(secondary.first, 14, modifier = Modifier.align(Alignment.CenterHorizontally).clickable { secondary.second() }.padding(top = 15.dp))
    }
}

@Composable private fun HappeningScreen(event: LifeEvent, entryStarts: Map<String, Long>, ripples: Map<String, CircleRipple>, back: () -> Unit, change: () -> Unit, resolve: () -> Unit) {
    PageFrame("正在发生", back = back) {
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) { OrganicCircle(listOf(event.visualSeed), listOf(event.id), entryStarts, ripples,
            Modifier.pointerInput(event.id) { detectTransformGestures { _, _, zoom, _ -> if (zoom < 0.72f) resolve() } }) }
        QuietText(elapsed(event), 12, Paper.faint, Modifier.padding(top = 18.dp))
        event.description?.let { QuietText(it, 17, modifier = Modifier.padding(top = 20.dp)) }
        Spacer(Modifier.height(20.dp)); Rule(); Spacer(Modifier.height(20.dp))
        LazyColumn(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(20.dp)) {
            items(event.changes.sortedBy { it.timestamp }, key = { it.id }) { item ->
                Row(horizontalArrangement = Arrangement.spacedBy(18.dp)) {
                    QuietText(timeLabel(item.timestamp), 12, Paper.muted)
                    QuietText("○", 10, Paper.line)
                    QuietText(item.content ?: "一瞬间")
                }
            }
        }
        QuietText("＋ 继续记录", modifier = Modifier.clickable(onClick = change).padding(vertical = 16.dp))
        QuietButton("归于平静", resolve)
    }
}

@Composable private fun ResolveScreen(back: () -> Unit, save: (EventStatus, String) -> Unit) {
    var final by rememberSaveable { mutableStateOf("") }
    PageFrame("有什么不同了吗？", "Has anything changed?", back) {
        Box(Modifier.height(160.dp).fillMaxWidth()) {
            if (final.isEmpty()) QuietText("最后……（可选）", 16, Paper.faint)
            BasicTextField(final, { final = it }, Modifier.fillMaxSize(), textStyle = androidx.compose.ui.text.TextStyle(fontFamily = Serif, fontSize = 17.sp, color = Paper.ink))
        }
        Spacer(Modifier.weight(1f))
        Choice("和之前一样。", "Nothing happened.") { save(EventStatus.unchanged, final) }
        Choice("有些不同了。", "Something changed.") { save(EventStatus.changed, final) }
        Choice("我还不知道。", "Not yet.", back)
    }
}
@Composable private fun Choice(title: String, subtitle: String, onClick: () -> Unit) {
    Column(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(vertical = 10.dp)) {
        QuietText(title, 18); Text(subtitle, fontFamily = Serif, fontStyle = FontStyle.Italic, fontSize = 13.sp, color = Paper.muted)
        Spacer(Modifier.height(13.dp)); Rule()
    }
}

@Composable private fun RetrospectiveScreen(back: () -> Unit, save: (String, String, String, EventStatus, Instant?, TimePrecision) -> Unit) {
    var initial by rememberSaveable { mutableStateOf("") }; var text by rememberSaveable { mutableStateOf("") }
    var final by rememberSaveable { mutableStateOf("") }; var status by rememberSaveable { mutableStateOf(EventStatus.unchanged) }
    var precision by rememberSaveable { mutableStateOf(TimePrecision.dateOnly) }
    var date by rememberSaveable { mutableStateOf(LocalDate.now().toString()) }
    var hour by rememberSaveable { mutableIntStateOf(12) }; var minute by rememberSaveable { mutableIntStateOf(0) }
    PageFrame("事后记录", "Looking back.", back) {
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(22.dp)) {
            LabeledInput("起初", initial) { initial = it }; LabeledInput("发生了什么", text) { text = it }; LabeledInput("最后", final) { final = it }
            PrecisionSelector(precision) { precision = it }
            if (precision != TimePrecision.unknown) DateControl(date, hour, minute, precision != TimePrecision.dateOnly, { date = it }, { h, m -> hour = h; minute = m })
            StatusSelector(status) { status = it }
        }
        QuietButton("记下这件事", {
            val occurred = if (precision == TimePrecision.unknown) null else LocalDate.parse(date).atTime(hour, minute).atZone(ZoneId.systemDefault()).toInstant()
            save(initial, text, final, status, occurred, precision)
        })
    }
}

@Composable private fun LabeledInput(label: String, value: String, onChange: (String) -> Unit) {
    Column {
        QuietText(label, 12, Paper.muted)
        Spacer(Modifier.height(9.dp))
        BasicTextField(value, onChange, Modifier.fillMaxWidth().heightIn(min = 40.dp), textStyle = androidx.compose.ui.text.TextStyle(fontFamily = Serif, fontSize = 16.sp, color = Paper.ink))
        Rule()
    }
}
@Composable private fun PrecisionSelector(value: TimePrecision, onChange: (TimePrecision) -> Unit) {
    var expanded by remember { mutableStateOf(false) }
    val labels = mapOf(TimePrecision.exact to "精确时间", TimePrecision.approximate to "大致时间", TimePrecision.dateOnly to "仅日期", TimePrecision.unknown to "不确定")
    Box { QuietText("时间精度 · ${labels[value]}", 15, modifier = Modifier.clickable { expanded = true }.padding(vertical = 10.dp))
        DropdownMenu(expanded, { expanded = false }) { TimePrecision.entries.forEach { item -> DropdownMenuItem(text = { QuietText(labels[item] ?: "") }, onClick = { onChange(item); expanded = false }) } }
    }
}
@Composable private fun StatusSelector(value: EventStatus, onChange: (EventStatus) -> Unit) {
    var expanded by remember { mutableStateOf(false) }
    Box { QuietText("结果 · ${when (value) { EventStatus.changed -> "有些不同了"; EventStatus.unchanged -> "和之前一样"; EventStatus.happening -> "正在发生" }}", 15, modifier = Modifier.clickable { expanded = true }.padding(vertical = 10.dp))
        DropdownMenu(expanded, { expanded = false }) { listOf(EventStatus.unchanged, EventStatus.changed).forEach { item -> DropdownMenuItem(text = { QuietText(if (item == EventStatus.changed) "有些不同了" else "和之前一样") }, onClick = { onChange(item); expanded = false }) } }
    }
}
@Composable private fun DateControl(date: String, hour: Int, minute: Int, showTime: Boolean,
                                   setDate: (String) -> Unit, setTime: (Int, Int) -> Unit) {
    val context = LocalContext.current
    QuietText("发生时间 · $date${if (showTime) "  %02d:%02d".format(hour, minute) else ""}", 15,
        modifier = Modifier.clickable {
            val d = LocalDate.parse(date)
            DatePickerDialog(context, { _, y, m, day -> setDate(LocalDate.of(y, m + 1, day).toString()) }, d.year, d.monthValue - 1, d.dayOfMonth).show()
        }.padding(vertical = 10.dp))
    if (showTime) QuietText("选择时刻", 13, Paper.muted, Modifier.clickable { TimePickerDialog(context, { _, h, m -> setTime(h, m) }, hour, minute, true).show() })
}

@Composable private fun HistoryScreen(events: List<LifeEvent>, back: () -> Unit, open: (String) -> Unit) {
    var month by rememberSaveable { mutableStateOf(YearMonth.now().toString()) }
    var selectedDay by rememberSaveable { mutableStateOf("") }
    val shownMonth = YearMonth.parse(month)
    val dates = events.filter { it.timePrecision != TimePrecision.unknown }.map { it.displayDate() }.toSet()
    val shown = events.filter { YearMonth.from(it.displayDate()) == shownMonth && (selectedDay.isEmpty() || (it.timePrecision != TimePrecision.unknown && it.displayDate().toString() == selectedDay)) }
        .sortedWith(compareBy<LifeEvent> { it.timePrecision == TimePrecision.unknown }.thenByDescending { it.displayDate() })
    PageFrame("证据", "Evidence.", back) {
        Row(Modifier.fillMaxWidth().padding(vertical = 12.dp), horizontalArrangement = Arrangement.SpaceBetween) {
            QuietText("‹", 23, modifier = Modifier.clickable { month = shownMonth.minusMonths(1).toString(); selectedDay = "" })
            QuietText("${shownMonth.year}年${shownMonth.monthValue}月", 15)
            QuietText("›", 23, modifier = Modifier.clickable { month = shownMonth.plusMonths(1).toString(); selectedDay = "" })
        }
        MonthGrid(shownMonth, dates, selectedDay) { selectedDay = if (selectedDay == it) "" else it }
        Spacer(Modifier.height(24.dp))
        if (selectedDay.isNotEmpty()) QuietText("显示整月", 12, Paper.muted, Modifier.clickable { selectedDay = "" }.padding(bottom = 8.dp))
        LazyColumn(Modifier.weight(1f)) {
            items(shown, key = { it.id }) { event ->
                Row(Modifier.fillMaxWidth().clickable { open(event.id) }.padding(vertical = 20.dp),
                    horizontalArrangement = Arrangement.spacedBy(15.dp), verticalAlignment = Alignment.CenterVertically) {
                    QuietText(if (event.timePrecision == TimePrecision.unknown) "？" else event.displayDate().dayOfMonth.toString(), 13, modifier = Modifier.width(25.dp))
                    QuietText(when (event.status) { EventStatus.changed -> "○ ─── ∿∿∿ ─── ◉"; EventStatus.happening -> "○ ─── ∿∿∿ ···"; else -> "○ ─── ∿∿∿ ─── ○" }, 16, modifier = Modifier.weight(1f))
                    event.durationSeconds()?.let { QuietText(duration(it), 11, Paper.faint) }
                }
                Rule()
            }
        }
        QuietText("无事发生过很多次。\nNothing happened, many times.", 13, Paper.muted)
    }
}
@Composable private fun MonthGrid(month: YearMonth, dates: Set<LocalDate>, selected: String, onSelect: (String) -> Unit) {
    val firstWeekday = (month.atDay(1).dayOfWeek.value % 7)
    val labels = listOf("日", "一", "二", "三", "四", "五", "六")
    Column {
        Row(Modifier.fillMaxWidth()) { labels.forEach { Box(Modifier.weight(1f), contentAlignment = Alignment.Center) { QuietText(it, 11, Paper.faint) } } }
        Spacer(Modifier.height(10.dp))
        val total = firstWeekday + month.lengthOfMonth()
        repeat((total + 6) / 7) { row ->
            Row(Modifier.fillMaxWidth()) {
                repeat(7) { col ->
                    val day = row * 7 + col - firstWeekday + 1
                    if (day in 1..month.lengthOfMonth()) {
                        val date = month.atDay(day)
                        Column(Modifier.weight(1f).height(34.dp).background(if (selected == date.toString()) Paper.secondary else Color.Transparent)
                            .clickable { onSelect(date.toString()) }, horizontalAlignment = Alignment.CenterHorizontally) {
                            QuietText(day.toString(), 12)
                            if (date in dates) Box(Modifier.size(3.dp).background(Paper.line))
                        }
                    } else Spacer(Modifier.weight(1f).height(34.dp))
                }
            }
        }
    }
}

@Composable private fun DetailScreen(event: LifeEvent, back: () -> Unit, edit: () -> Unit, delete: () -> Unit) {
    var confirm by remember { mutableStateOf(false) }
    if (confirm) AlertDialog(onDismissRequest = { confirm = false }, title = { QuietText("删除这件事？", 18) },
        text = { QuietText("此操作无法撤销。", 14) }, confirmButton = { TextButton(onClick = { confirm = false; delete() }) { Text("删除") } },
        dismissButton = { TextButton(onClick = { confirm = false }) { Text("取消") } }, containerColor = Paper.background, shape = RectangleShape)
    Column(Modifier.fillMaxSize().background(Paper.background).windowInsetsPadding(WindowInsets.safeDrawing).padding(30.dp)) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            QuietText("‹ 返回", 14, modifier = Modifier.clickable(onClick = back))
            QuietText("编辑", 14, modifier = Modifier.clickable(onClick = edit))
        }
        QuietText(if (event.timePrecision == TimePrecision.unknown) "发生时间不确定" else dateLabel(event.displayDate()), 13, Paper.muted, Modifier.padding(top = 30.dp))
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) { OrganicCircle(listOf(event.visualSeed)) }
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(26.dp)) {
            event.initialState?.let { DetailSection("起初", it) }
            event.description?.let { DetailSection("发生了什么", it) }
            event.changes.sortedBy { it.timestamp }.forEach { change -> Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                QuietText(timeLabel(change.timestamp), 12, Paper.muted); QuietText(change.content ?: "一瞬间")
            } }
            event.finalState?.let { DetailSection("最后", it) }
            QuietText(when (event.status) { EventStatus.unchanged -> "一切都和之前一样。"; EventStatus.changed -> "有些不同了。"; else -> "仍在发生。" })
        }
        QuietText("删除这件事", 13, Paper.muted, Modifier.align(Alignment.CenterHorizontally).clickable { confirm = true }.padding(16.dp))
    }
}
@Composable private fun DetailSection(title: String, content: String) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) { QuietText(title, 12, Paper.muted); QuietText(content, 17) }
}

@Composable private fun EditScreen(original: LifeEvent, back: () -> Unit, save: (LifeEvent) -> Unit) {
    var initial by rememberSaveable(original.id) { mutableStateOf(original.initialState ?: "") }
    var text by rememberSaveable(original.id) { mutableStateOf(original.description ?: "") }
    var final by rememberSaveable(original.id) { mutableStateOf(original.finalState ?: "") }
    var status by rememberSaveable(original.id) { mutableStateOf(original.status) }
    var precision by rememberSaveable(original.id) { mutableStateOf(original.timePrecision) }
    var timeConfirmed by rememberSaveable(original.id) { mutableStateOf(true) }
    var date by rememberSaveable(original.id) { mutableStateOf(original.displayDate().toString()) }
    val originalEnd = original.endedAt?.let(Instant::parse)
    val initialStartTime = original.startedAt?.let { Instant.parse(it).atZone(ZoneId.systemDefault()).toLocalTime() } ?: LocalTime.NOON
    var startHour by rememberSaveable(original.id) { mutableIntStateOf(initialStartTime.hour) }
    var startMinute by rememberSaveable(original.id) { mutableIntStateOf(initialStartTime.minute) }
    var endDate by rememberSaveable(original.id) { mutableStateOf(originalEnd?.atZone(ZoneId.systemDefault())?.toLocalDate()?.toString() ?: "") }
    val initialEndTime = originalEnd?.atZone(ZoneId.systemDefault())?.toLocalTime() ?: LocalTime.NOON
    var endHour by rememberSaveable(original.id) { mutableIntStateOf(initialEndTime.hour) }
    var endMinute by rememberSaveable(original.id) { mutableIntStateOf(initialEndTime.minute) }
    val start = if (precision == TimePrecision.unknown) null else LocalDate.parse(date).atTime(startHour, startMinute).atZone(ZoneId.systemDefault()).toInstant()
    val end = endDate.takeIf { it.isNotEmpty() }?.let { LocalDate.parse(it).atTime(endHour, endMinute).atZone(ZoneId.systemDefault()).toInstant() }
    val invalid = start != null && end != null && end.isBefore(start)
    PageFrame("编辑事件", back = back) {
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(20.dp)) {
            LabeledInput("起初", initial) { initial = it }; LabeledInput("发生了什么", text) { text = it }; LabeledInput("最后", final) { final = it }
            if (original.captureMode == CaptureMode.retrospective) PrecisionSelector(precision) { next ->
                if (precision == TimePrecision.unknown && next != TimePrecision.unknown) timeConfirmed = false
                precision = next
            }
            if (precision != TimePrecision.unknown) DateControl(date, startHour, startMinute, precision != TimePrecision.dateOnly, { date = it; timeConfirmed = true }, { h, m -> startHour = h; startMinute = m; timeConfirmed = true })
            if (original.endedAt != null) {
                val context = LocalContext.current
                QuietText("结束日期 · $endDate", 15, modifier = Modifier.clickable {
                    val current = LocalDate.parse(endDate)
                    DatePickerDialog(context, { _, y, m, day -> endDate = LocalDate.of(y, m + 1, day).toString() }, current.year, current.monthValue - 1, current.dayOfMonth).show()
                })
                QuietText("结束时刻 · %02d:%02d".format(endHour, endMinute), 13, Paper.muted, Modifier.clickable {
                    TimePickerDialog(context, { _, h, m -> endHour = h; endMinute = m }, endHour, endMinute, true).show()
                })
            }
            StatusSelector(status) { status = it }
            if (invalid) QuietText("结束时间不能早于开始时间。", 12, Paper.muted)
            if (!timeConfirmed && precision != TimePrecision.unknown) QuietText("请明确选择发生日期或时间。", 12, Paper.muted)
        }
        QuietButton("保存", {
            val startUnchanged = original.startedAt != null && date == original.displayDate().toString() &&
                startHour == initialStartTime.hour && startMinute == initialStartTime.minute
            val endUnchanged = originalEnd != null && endDate == originalEnd.atZone(ZoneId.systemDefault()).toLocalDate().toString() &&
                endHour == initialEndTime.hour && endMinute == initialEndTime.minute
            val started = if (precision == TimePrecision.unknown) null else if (startUnchanged) original.startedAt else start?.toString()
            val ended = if (status == EventStatus.happening || precision == TimePrecision.unknown) null else if (endUnchanged) original.endedAt else end?.toString()
            save(original.copy(initialState = initial.optionalText(), description = text.optionalText(), finalState = final.optionalText(),
                status = status, timePrecision = precision, localDate = if (precision == TimePrecision.dateOnly) date else null, startedAt = started, endedAt = ended))
        }, enabled = !invalid && (timeConfirmed || precision == TimePrecision.unknown))
    }
}

@Composable private fun SettingsScreen(back: () -> Unit) {
    PageFrame("设置", "Settings.", back) {
        Rule(); Spacer(Modifier.height(20.dp))
        QuietText("所有记录只保存在这台设备上。无需账号，也无需网络连接。", 16)
        Spacer(Modifier.weight(1f)); QuietText("无事发生 · Nothing Happened", 12, Paper.faint)
    }
}

@Composable private fun SettlementOverlay(seed: Int, changed: Boolean) {
    var settled by remember(seed) { mutableStateOf(false) }
    LaunchedEffect(seed) { settled = true }
    val progress by androidx.compose.animation.core.animateFloatAsState(if (settled) 1f else 0f,
        animationSpec = androidx.compose.animation.core.tween(2400), label = "settlement")
    Column(Modifier.fillMaxSize().background(Paper.background).windowInsetsPadding(WindowInsets.safeDrawing),
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
        OrganicCircle(listOf(seed), turbulence = 1f - progress, displacement = OrganicMath.settlementDisplacement(progress.toDouble(), changed).toFloat())
        Spacer(Modifier.height(19.dp))
        QuietText("无 事 发 生", 27, modifier = Modifier.graphicsLayer(alpha = progress))
        Text("Nothing happened.", Modifier.graphicsLayer(alpha = progress).padding(top = 16.dp), fontFamily = Serif, fontStyle = FontStyle.Italic, fontSize = 15.sp, color = Paper.muted)
    }
}
