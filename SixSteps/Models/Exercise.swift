import Foundation

/// 6種目。それぞれに10段のステップがある。
enum ExerciseKind: String, Codable, CaseIterable, Identifiable {
    case pushup
    case squat
    case pullup
    case legRaise
    case bridge
    case handstandPushup

    var id: String { rawValue }

    /// 画面に出す種目名。
    var displayName: String { NSLocalizedString(nameKey, comment: "") }

    var nameKey: String {
        switch self {
        case .pushup: return "exercise_pushup"
        case .squat: return "exercise_squat"
        case .pullup: return "exercise_pullup"
        case .legRaise: return "exercise_legraise"
        case .bridge: return "exercise_bridge"
        case .handstandPushup: return "exercise_handstand_pushup"
        }
    }

    /// 計測に載せる種目の識別子。翻訳と無関係に固定しておく
    /// (表示名を送ると、言語ごとに別の種目として集計されてしまう)。
    var analyticsID: String { rawValue }

    var symbol: String {
        switch self {
        case .pushup: return "figure.strengthtraining.functional"
        case .squat: return "figure.cooldown"
        case .pullup: return "figure.play"
        case .legRaise: return "figure.core.training"
        case .bridge: return "figure.flexibility"
        case .handstandPushup: return "figure.gymnastics"
        }
    }

    /// 器具が要るステップがあるものは、始める前に用意が要る。
    var equipmentNote: String? {
        switch self {
        case .pullup: return NSLocalizedString("equipment_pullup", comment: "")
        case .legRaise: return NSLocalizedString("equipment_legraise", comment: "")
        default: return nil
        }
    }

    var steps: [ProgressionStep] { ExerciseCatalog.steps(for: self) }
}

/// 10段の名前と、目標回数の初期値。
///
/// 段の名前は自重トレーニングで広く使われている動作の呼び名。
/// **目標回数は、段の難しさと種目の性質だけから機械的に決めた目安で、
/// 特定の本やプログラムの表を写したものではない。**
/// 自分の本やコーチの指示に合わせて、設定画面でステップごとに直せる
/// (直した値は端末に保存され、この初期値より優先される)。
enum ExerciseCatalog {

    static func steps(for kind: ExerciseKind) -> [ProgressionStep] {
        let names = stepNames(for: kind)
        return names.enumerated().map { index, name in
            let number = index + 1
            let (b, i, p) = standards(for: kind, step: number)
            return ProgressionStep(number: number, name: name,
                                   beginner: b, intermediate: i, progression: p)
        }
    }

    // MARK: - 目標回数の決め方

    /// 種目ごとの「いちばんやさしい段で目指す回数」。
    /// 自重の負荷が軽い種目ほど多く、重い種目ほど少ない。
    private static func baseReps(_ kind: ExerciseKind) -> Int {
        switch kind {
        case .pushup, .squat: return 40
        case .legRaise: return 25
        case .bridge: return 20
        case .pullup: return 15
        case .handstandPushup: return 12
        }
    }

    /// 静止して耐える段(逆立ち系の最初の3段)は、回数ではなく秒で数える。
    private static func isHold(_ kind: ExerciseKind, _ step: Int) -> Bool {
        kind == .handstandPushup && step <= 3
    }

    private static func standards(for kind: ExerciseKind,
                                  step: Int) -> (Standard, Standard, Standard) {
        if isHold(kind, step) {
            // 15秒 → 30秒 → 60秒。段が上がるほど基準は短くする。
            // **5の倍数に丸める。** 記録シートも設定も秒のStepperは5秒刻みなので、
            // 11秒や22秒を目標にすると、その値ちょうどに合わせられない。
            let toFive = { (v: Int) in max(5, v / 5 * 5) }
            let top = [60, 45, 30][step - 1]
            return (Standard(1, toFive(max(10, top / 4)), .seconds),
                    Standard(1, toFive(max(15, top / 2)), .seconds),
                    Standard(1, toFive(top), .seconds))
        }

        // 段が1つ上がるごとに7%ずつ目標回数を下げる。下限は3回
        let decay = max(0.28, 1.0 - 0.07 * Double(step - 1))
        let top = max(3, Int((Double(baseReps(kind)) * decay).rounded()))

        // やさしい段は3セット、難しい段は2セットで組む
        let topSets = step <= 4 ? 3 : 2
        return (Standard(1, max(1, Int((Double(top) * 0.45).rounded()))),
                Standard(2, max(2, Int((Double(top) * 0.7).rounded()))),
                Standard(topSets, top))
    }

    // MARK: - 段の名前

    /// 段の名前は Localizable.strings のキーで返す。
    /// 日本語と英語で表記が違ううえ、直した基準は名前ごと端末に保存されるので、
    /// モデルには翻訳済みの文字列ではなくキーを入れる。
    private static func stepNames(for kind: ExerciseKind) -> [String] {
        let prefix: String
        switch kind {
        case .pushup: prefix = "step_pushup"
        case .squat: prefix = "step_squat"
        case .pullup: prefix = "step_pullup"
        case .legRaise: prefix = "step_legraise"
        case .bridge: prefix = "step_bridge"
        case .handstandPushup: prefix = "step_handstand_pushup"
        }
        return (1...10).map { "\(prefix)_\($0)" }
    }
}
