import SwiftUI

func elapsed(_ event: LifeEvent, at now: Date) -> String {
    guard let start = event.startedAt else { return "" }
    let minutes = max(0, Int(now.timeIntervalSince(start) / 60))
    if minutes < 1 { return "刚刚" }
    if minutes < 60 { return "\(minutes) 分钟" }
    if minutes < 1440 { return "\(minutes / 60) 小时" }
    return "\(minutes / 1440) 天"
}

