import Foundation

enum EventStatus: String, Codable { case happening, unchanged, changed }
enum CaptureMode: String, Codable { case realtime, retrospective }
enum TimePrecision: String, Codable, CaseIterable { case exact, approximate, dateOnly, unknown }

extension String {
    var nilIfBlank: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
