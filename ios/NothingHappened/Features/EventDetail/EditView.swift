import SwiftUI

struct EditView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var event: LifeEvent
    @State private var timeConfirmed = true
    @State private var submitting = false
    private let originalStatus: EventStatus
    private let originalMode: CaptureMode
    var save: (LifeEvent) -> Void
    private var invalidDates: Bool {
        guard let start = event.startedAt, let end = event.endedAt else { return false }
        return end < start
    }
    init(event: LifeEvent, save: @escaping (LifeEvent) -> Void) {
        _event = State(initialValue: event); originalStatus = event.status; originalMode = event.captureMode; self.save = save
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Button("×") { dismiss() }.font(serif(28))
            Text("编辑事件").font(serif(27))
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    editField("起初", value: $event.initialState)
                    editField("发生了什么", value: $event.description)
                    editField("最后", value: $event.finalState)
                    if event.captureMode == .retrospective {
                        Picker("时间精度", selection: Binding(get: { event.timePrecision }, set: { precision in
                            if event.timePrecision == .unknown && precision != .unknown { timeConfirmed = false; event.startedAt = nil }
                            if precision == .unknown { event.startedAt = nil; event.endedAt = nil; event.localDate = nil }
                            if precision != .dateOnly { event.localDate = nil }
                            event.timePrecision = precision
                        })) {
                            Text("精确时间").tag(TimePrecision.exact)
                            Text("大致时间").tag(TimePrecision.approximate)
                            Text("仅日期").tag(TimePrecision.dateOnly)
                            Text("不确定").tag(TimePrecision.unknown)
                        }
                    }
                    if event.timePrecision != .unknown {
                        DatePicker("开始时间", selection: Binding(get: { event.startedAt ?? event.createdAt }, set: { event.startedAt = $0; timeConfirmed = true }), displayedComponents: event.timePrecision == .dateOnly ? [.date] : [.date, .hourAndMinute])
                    }
                    if event.endedAt != nil {
                        DatePicker("结束时间", selection: Binding(get: { event.endedAt ?? Date() }, set: { event.endedAt = $0 }), displayedComponents: [.date, .hourAndMinute])
                    }
                    Picker("状态", selection: $event.status) {
                        if originalStatus == .happening && originalMode == .realtime { Text("正在发生").tag(EventStatus.happening) }
                        Text("和之前一样").tag(EventStatus.unchanged)
                        Text("有些不同了").tag(EventStatus.changed)
                    }
                }.font(serif(15))
            }
            if invalidDates {
                Text("结束时间不能早于开始时间。").font(serif(12)).foregroundStyle(Palette.muted)
            }
            if !timeConfirmed && event.timePrecision != .unknown { Text("请明确选择发生日期或时间。").font(serif(12)).foregroundStyle(Palette.muted) }
            Button("保存") {
                guard !submitting else { return }
                submitting = true
                if event.timePrecision == .unknown { event.startedAt = nil; event.endedAt = nil; event.localDate = nil }
                if event.timePrecision != .dateOnly { event.localDate = nil }
                if event.timePrecision == .dateOnly, let start = event.startedAt {
                    let parts = Calendar.current.dateComponents([.year, .month, .day], from: start)
                    event.localDate = String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
                }
                if event.status == .happening { event.endedAt = nil }
                if event.status != .happening && event.captureMode == .realtime && event.endedAt == nil { event.endedAt = Date() }
                save(event)
                submitting = false
            }.font(serif(17)).frame(maxWidth: .infinity).padding(16).overlay(Rectangle().stroke(Palette.line, lineWidth: 0.8))
                .disabled(invalidDates || (!timeConfirmed && event.timePrecision != .unknown))
        }.padding(30).paper()
    }
    func editField(_ title: String, value: Binding<String?>) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(serif(12)).foregroundStyle(Palette.muted)
            TextField("可留空", text: Binding(get: { value.wrappedValue ?? "" }, set: { value.wrappedValue = $0.nilIfBlank }), axis: .vertical).lineLimit(2...5)
            Palette.divider.frame(height: 1)
        }
    }
}
