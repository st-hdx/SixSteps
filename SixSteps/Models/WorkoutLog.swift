import Foundation

/// 1回ぶんの記録。「12/30に腕立てのステップ5を10回・8回やった」
struct WorkoutLog: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var date: Date
    var kind: ExerciseKind
    var step: Int
    /// セットごとの回数(または秒)。入れた順に並ぶ。
    var sets: [Int]
    var unit: StandardUnit

    var total: Int { sets.reduce(0, +) }

    /// 「10・8」のような一覧表示。
    var setsLabel: String {
        sets.map(String.init).joined(separator: " ・ ") + unit.suffix
    }
}
