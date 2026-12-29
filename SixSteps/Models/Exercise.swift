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

    var name: String {
        switch self {
        case .pushup: return "腕立て伏せ"
        case .squat: return "スクワット"
        case .pullup: return "懸垂"
        case .legRaise: return "レッグレイズ"
        case .bridge: return "ブリッジ"
        case .handstandPushup: return "逆立ち腕立て伏せ"
        }
    }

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
        case .pullup: return "ステップ4以降は鉄棒かぶら下がれる場所が要る"
        case .legRaise: return "ステップ6以降は鉄棒かぶら下がれる場所が要る"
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
            // 15秒 → 30秒 → 60秒。段が上がるほど基準は短くする
            let top = [60, 45, 30][step - 1]
            return (Standard(1, max(10, top / 4), .seconds),
                    Standard(1, max(15, top / 2), .seconds),
                    Standard(1, top, .seconds))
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

    private static func stepNames(for kind: ExerciseKind) -> [String] {
        switch kind {
        case .pushup:
            return ["壁腕立て伏せ", "斜め腕立て伏せ", "膝つき腕立て伏せ", "ハーフ腕立て伏せ",
                    "フル腕立て伏せ", "ナロー腕立て伏せ", "非対称腕立て伏せ",
                    "ハーフ片手腕立て伏せ", "レバー腕立て伏せ", "片手腕立て伏せ"]
        case .squat:
            return ["肩立ちスクワット", "ジャックナイフスクワット", "支持つきスクワット",
                    "ハーフスクワット", "フルスクワット", "ナロースクワット",
                    "非対称スクワット", "ハーフ片脚スクワット", "補助つき片脚スクワット",
                    "片脚スクワット"]
        case .pullup:
            return ["垂直懸垂", "水平懸垂", "ジャックナイフ懸垂", "ハーフ懸垂", "フル懸垂",
                    "ナロー懸垂", "非対称懸垂", "ハーフ片手懸垂", "補助つき片手懸垂", "片手懸垂"]
        case .legRaise:
            return ["ニータック", "床ニーレイズ", "床曲げ脚上げ", "床カエル脚上げ",
                    "床伸ばし脚上げ", "ぶら下がりニーレイズ", "ぶら下がり曲げ脚上げ",
                    "ぶら下がりカエル脚上げ", "部分的な伸ばし脚上げ", "ぶら下がり伸ばし脚上げ"]
        case .bridge:
            return ["ショートブリッジ", "ストレートブリッジ", "傾斜ブリッジ", "ヘッドブリッジ",
                    "ハーフブリッジ", "フルブリッジ", "壁歩きブリッジ(下り)",
                    "壁歩きブリッジ(上り)", "クロージングブリッジ", "立ち上がりブリッジ"]
        case .handstandPushup:
            return ["壁ヘッドスタンド", "クロウスタンド", "壁ハンドスタンド",
                    "ハーフ逆立ち腕立て伏せ", "逆立ち腕立て伏せ", "ナロー逆立ち腕立て伏せ",
                    "非対称逆立ち腕立て伏せ", "ハーフ片手逆立ち腕立て伏せ",
                    "レバー逆立ち腕立て伏せ", "片手逆立ち腕立て伏せ"]
        }
    }
}
