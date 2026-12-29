import Foundation

/// 基準の単位。回数で数える種目と、秒で数える種目(ヘッドスタンド系)がある。
enum StandardUnit: String, Codable {
    case reps
    case seconds

    var suffix: String {
        switch self {
        case .reps: return "回"
        case .seconds: return "秒"
        }
    }
}

/// 「2セット×10回」のような1つの基準。
struct Standard: Codable, Equatable, Hashable {
    var sets: Int
    var value: Int
    var unit: StandardUnit

    init(_ sets: Int, _ value: Int, _ unit: StandardUnit = .reps) {
        self.sets = sets
        self.value = value
        self.unit = unit
    }

    /// 表示用。「2セット×10回」
    var label: String {
        "\(sets)セット×\(value)\(unit.suffix)"
    }

    /// 記録したセット列がこの基準を満たしているか。
    /// 規定のセット数ぶん、すべてが規定値以上であることを求める。
    func isMet(by recorded: [Int]) -> Bool {
        guard recorded.count >= sets else { return false }
        return recorded.prefix(sets).allSatisfy { $0 >= value }
    }
}

/// 達成度の3段階。
enum StandardLevel: String, Codable, CaseIterable, Identifiable {
    case beginner
    case intermediate
    case progression

    var id: String { rawValue }

    var label: String {
        switch self {
        case .beginner: return "初級"
        case .intermediate: return "中級"
        case .progression: return "上級"
        }
    }

    /// 上級の基準は「次のステップに進んでよい」の合図。
    var note: String {
        switch self {
        case .beginner: return "このステップに取り組める"
        case .intermediate: return "折り返し地点"
        case .progression: return "次のステップへ進める"
        }
    }
}

/// 1つのステップ(10段のうちの1段)。
struct ProgressionStep: Codable, Identifiable, Hashable {
    var number: Int
    var name: String
    var beginner: Standard
    var intermediate: Standard
    var progression: Standard

    var id: Int { number }

    var unit: StandardUnit { progression.unit }

    func standard(_ level: StandardLevel) -> Standard {
        switch level {
        case .beginner: return beginner
        case .intermediate: return intermediate
        case .progression: return progression
        }
    }

    /// 記録したセット列が到達している最上位の段階。どれも満たしていなければ nil。
    func reachedLevel(with sets: [Int]) -> StandardLevel? {
        for level in [StandardLevel.progression, .intermediate, .beginner] where standard(level).isMet(by: sets) {
            return level
        }
        return nil
    }
}
