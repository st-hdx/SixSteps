import SwiftUI

enum Theme {
    static let accent = Color(red: 0.42, green: 0.36, blue: 0.78)

    /// 到達した段階ごとの色。未到達は灰色。
    static func color(for level: StandardLevel?) -> Color {
        switch level {
        case .none: return .secondary
        case .beginner: return .orange
        case .intermediate: return .blue
        case .progression: return .green
        }
    }
}
