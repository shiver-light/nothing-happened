import SwiftUI

struct RetrospectiveView: View {
    @State private var initial = ""
    @State private var description = ""
    @State private var final = ""
    @State private var date = Date()
    @State private var precision: TimePrecision = .dateOnly
    @State private var status: EventStatus = .unchanged
    var save: (String, String, String, EventStatus, Date?, TimePrecision) -> Void
    var body: some View {
        FormPage(title: "事后记录", subtitle: "Looking back.") {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Field("起初", text: $initial)
                    Field("发生了什么", text: $description)
                    Field("最后", text: $final)
                    Picker("时间精度", selection: $precision) {
                        Text("精确时间").tag(TimePrecision.exact)
                        Text("大致时间").tag(TimePrecision.approximate)
                        Text("仅日期").tag(TimePrecision.dateOnly)
                        Text("不确定").tag(TimePrecision.unknown)
                    }.font(serif(15))
                    if precision != .unknown { DatePicker("发生时间", selection: $date, in: ...Date(), displayedComponents: precision == .dateOnly ? [.date] : [.date, .hourAndMinute]).font(serif(15)) }
                    Picker("结果", selection: $status) {
                        Text("和之前一样").tag(EventStatus.unchanged)
                        Text("有些不同了").tag(EventStatus.changed)
                    }.font(serif(15))
                }
            }
            PrimaryButton("记下这件事") { save(initial, description, final, status, precision == .unknown ? nil : date, precision) }
        }
    }
}

