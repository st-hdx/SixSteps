import Foundation

/// 基準の単位。回数で数える種目と、秒で数える種目(ヘッドスタンド系)がある。
enum StandardUnit: String, Codable {
    case reps
    case seconds

    /// 「10回」「30秒」。言語で語順も単位も変わるので、連結せず書式で作る。
    func formatted(_ value: Int) -> String {
        let key = self == .reps ? "value_reps" : "value_seconds"
        return String(format: NSLocalizedString(key, comment: ""), value)
    }

    /// 「10 ・ 8回」。セット列をまとめて1つの単位で締める。
    func formattedList(_ values: [Int]) -> String {
        let separator = NSLocalizedString("sets_separator", comment: "")
        let joined = values.map(String.init).joined(separator: separator)
        let key = self == .reps ? "sets_label_reps" : "sets_label_seconds"
        return String(format: NSLocalizedString(key, comment: ""), joined)
    }

    /// 基準を直す画面での見出し(「回数」「秒数」)。
    var editorTitleKey: String {
        self == .reps ? "standard_reps" : "standard_seconds"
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

    /// 表示用。「2セット×10回」/「2 × 10 reps」
    var label: String {
        let key = unit == .reps ? "standard_label_reps" : "standard_label_seconds"
        return String(format: NSLocalizedString(key, comment: ""), sets, value)
    }

    /// 記録したセット列がこの基準を満たしているか。
    /// 規定のセット数ぶんが規定値以上であればよく、**何セット目かは問わない。**
    ///
    /// 入れた順の先頭から数えると、ウォームアップの軽いセットを1つ目に置く人が
    /// 何回やっても進級できなくなる(4回・29回・29回が初級どまりになる)。
    /// 0回のセットは「やらなかった枠」なので数に入れない。保存時にも落としている。
    func isMet(by recorded: [Int]) -> Bool {
        let done = recorded.filter { $0 > 0 }.sorted(by: >)
        guard done.count >= sets else { return false }
        return done.prefix(sets).allSatisfy { $0 >= value }
    }
}

/// 達成度の3段階。
enum StandardLevel: String, Codable, CaseIterable, Identifiable {
    case beginner
    case intermediate
    case progression

    var id: String { rawValue }

    var label: String {
        NSLocalizedString(labelKey, comment: "")
    }

    var labelKey: String {
        switch self {
        case .beginner: return "level_beginner"
        case .intermediate: return "level_intermediate"
        case .progression: return "level_progression"
        }
    }

    /// 上級の基準は「次のステップに進んでよい」の合図。
    var note: String {
        switch self {
        case .beginner: return NSLocalizedString("level_note_beginner", comment: "")
        case .intermediate: return NSLocalizedString("level_note_intermediate", comment: "")
        case .progression: return NSLocalizedString("level_note_progression", comment: "")
        }
    }
}

/// 1つのステップ(10段のうちの1段)。
struct ProgressionStep: Codable, Identifiable, Hashable {
    var number: Int
    /// 段の名前は Localizable.strings のキーで持つ("step_bridge_9" など)。
    /// 直した基準は端末に保存されるので、名前そのものを入れると
    /// 端末の言語を変えたときに古い言語のまま残る。
    var name: String

    var beginner: Standard
    var intermediate: Standard
    var progression: Standard

    var id: Int { number }

    /// 画面に出す名前。
    var displayName: String { NSLocalizedString(name, comment: "") }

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
