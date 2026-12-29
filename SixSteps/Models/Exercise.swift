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

/// 10段の初期値。
///
/// **この数字は目安として入れてあるだけで、本の表そのものではない。**
/// 手元の本と違っていたら、設定画面でステップごとに直せるようにしてある
/// (直した値は端末に保存され、この表より優先される)。
enum ExerciseCatalog {

    static func steps(for kind: ExerciseKind) -> [ProgressionStep] {
        switch kind {
        case .pushup: return pushups
        case .squat: return squats
        case .pullup: return pullups
        case .legRaise: return legRaises
        case .bridge: return bridges
        case .handstandPushup: return handstandPushups
        }
    }

    private static func step(_ n: Int, _ name: String,
                             _ b: Standard, _ i: Standard, _ p: Standard) -> ProgressionStep {
        ProgressionStep(number: n, name: name, beginner: b, intermediate: i, progression: p)
    }

    static let pushups: [ProgressionStep] = [
        step(1,  "壁腕立て伏せ",          Standard(1, 10), Standard(2, 25), Standard(3, 50)),
        step(2,  "斜め腕立て伏せ",        Standard(1, 10), Standard(2, 20), Standard(3, 40)),
        step(3,  "膝つき腕立て伏せ",      Standard(1, 10), Standard(2, 15), Standard(3, 30)),
        step(4,  "ハーフ腕立て伏せ",      Standard(1, 8),  Standard(2, 12), Standard(2, 25)),
        step(5,  "フル腕立て伏せ",        Standard(1, 5),  Standard(2, 10), Standard(2, 20)),
        step(6,  "ナロー腕立て伏せ",      Standard(1, 5),  Standard(2, 10), Standard(2, 20)),
        step(7,  "非対称腕立て伏せ",      Standard(1, 5),  Standard(2, 10), Standard(2, 20)),
        step(8,  "ハーフ片手腕立て伏せ",  Standard(1, 5),  Standard(2, 10), Standard(2, 20)),
        step(9,  "レバー腕立て伏せ",      Standard(1, 5),  Standard(2, 10), Standard(2, 20)),
        step(10, "片手腕立て伏せ",        Standard(1, 5),  Standard(2, 10), Standard(1, 100)),
    ]

    static let squats: [ProgressionStep] = [
        step(1,  "肩立ちスクワット",        Standard(1, 10), Standard(2, 25), Standard(3, 50)),
        step(2,  "ジャックナイフスクワット", Standard(1, 10), Standard(2, 20), Standard(3, 40)),
        step(3,  "支持つきスクワット",      Standard(1, 10), Standard(2, 15), Standard(3, 30)),
        step(4,  "ハーフスクワット",        Standard(1, 8),  Standard(2, 35), Standard(2, 50)),
        step(5,  "フルスクワット",          Standard(1, 5),  Standard(2, 10), Standard(2, 30)),
        step(6,  "ナロースクワット",        Standard(1, 5),  Standard(2, 10), Standard(2, 20)),
        step(7,  "非対称スクワット",        Standard(1, 5),  Standard(2, 10), Standard(2, 20)),
        step(8,  "ハーフ片脚スクワット",    Standard(1, 5),  Standard(2, 10), Standard(2, 20)),
        step(9,  "補助つき片脚スクワット",  Standard(1, 5),  Standard(2, 10), Standard(2, 20)),
        step(10, "片脚スクワット",          Standard(1, 5),  Standard(2, 10), Standard(2, 50)),
    ]

    static let pullups: [ProgressionStep] = [
        step(1,  "垂直懸垂",              Standard(1, 10), Standard(2, 20), Standard(3, 40)),
        step(2,  "水平懸垂",              Standard(1, 10), Standard(2, 20), Standard(3, 30)),
        step(3,  "ジャックナイフ懸垂",    Standard(1, 10), Standard(2, 15), Standard(3, 20)),
        step(4,  "ハーフ懸垂",            Standard(1, 8),  Standard(2, 11), Standard(2, 15)),
        step(5,  "フル懸垂",              Standard(1, 5),  Standard(2, 8),  Standard(2, 10)),
        step(6,  "ナロー懸垂",            Standard(1, 5),  Standard(2, 8),  Standard(2, 10)),
        step(7,  "非対称懸垂",            Standard(1, 5),  Standard(2, 7),  Standard(2, 9)),
        step(8,  "ハーフ片手懸垂",        Standard(1, 4),  Standard(2, 6),  Standard(2, 8)),
        step(9,  "補助つき片手懸垂",      Standard(1, 3),  Standard(2, 5),  Standard(2, 7)),
        step(10, "片手懸垂",              Standard(1, 1),  Standard(2, 3),  Standard(2, 6)),
    ]

    static let legRaises: [ProgressionStep] = [
        step(1,  "ニータック",                  Standard(1, 10), Standard(2, 25), Standard(3, 40)),
        step(2,  "床ニーレイズ",                Standard(1, 10), Standard(2, 20), Standard(3, 35)),
        step(3,  "床曲げ脚上げ",                Standard(1, 10), Standard(2, 15), Standard(3, 30)),
        step(4,  "床カエル脚上げ",              Standard(1, 10), Standard(2, 15), Standard(3, 25)),
        step(5,  "床伸ばし脚上げ",              Standard(1, 10), Standard(2, 15), Standard(2, 20)),
        step(6,  "ぶら下がりニーレイズ",        Standard(1, 10), Standard(2, 15), Standard(2, 20)),
        step(7,  "ぶら下がり曲げ脚上げ",        Standard(1, 10), Standard(2, 15), Standard(2, 15)),
        step(8,  "ぶら下がりカエル脚上げ",      Standard(1, 5),  Standard(2, 10), Standard(2, 15)),
        step(9,  "部分的な伸ばし脚上げ",        Standard(1, 5),  Standard(2, 10), Standard(2, 15)),
        step(10, "ぶら下がり伸ばし脚上げ",      Standard(1, 5),  Standard(2, 10), Standard(2, 30)),
    ]

    static let bridges: [ProgressionStep] = [
        step(1,  "ショートブリッジ",          Standard(1, 10), Standard(2, 25), Standard(3, 50)),
        step(2,  "ストレートブリッジ",        Standard(1, 10), Standard(2, 20), Standard(3, 40)),
        step(3,  "傾斜ブリッジ",              Standard(1, 8),  Standard(2, 15), Standard(3, 30)),
        step(4,  "ヘッドブリッジ",            Standard(1, 8),  Standard(2, 15), Standard(2, 25)),
        step(5,  "ハーフブリッジ",            Standard(1, 8),  Standard(2, 15), Standard(2, 20)),
        step(6,  "フルブリッジ",              Standard(1, 6),  Standard(2, 10), Standard(2, 15)),
        step(7,  "壁歩きブリッジ(下り)",      Standard(1, 3),  Standard(2, 6),  Standard(2, 10)),
        step(8,  "壁歩きブリッジ(上り)",      Standard(1, 2),  Standard(2, 4),  Standard(2, 8)),
        step(9,  "クロージングブリッジ",      Standard(1, 1),  Standard(2, 3),  Standard(2, 6)),
        step(10, "立ち上がりブリッジ",        Standard(1, 1),  Standard(2, 3),  Standard(2, 30)),
    ]

    static let handstandPushups: [ProgressionStep] = [
        step(1,  "壁ヘッドスタンド",                Standard(1, 30, .seconds), Standard(1, 60, .seconds), Standard(1, 120, .seconds)),
        step(2,  "クロウスタンド",                  Standard(1, 10, .seconds), Standard(1, 30, .seconds), Standard(1, 60, .seconds)),
        step(3,  "壁ハンドスタンド",                Standard(1, 30, .seconds), Standard(1, 60, .seconds), Standard(1, 120, .seconds)),
        step(4,  "ハーフ逆立ち腕立て伏せ",          Standard(1, 5),  Standard(2, 10), Standard(2, 20)),
        step(5,  "逆立ち腕立て伏せ",                Standard(1, 5),  Standard(2, 10), Standard(2, 15)),
        step(6,  "ナロー逆立ち腕立て伏せ",          Standard(1, 5),  Standard(2, 9),  Standard(2, 12)),
        step(7,  "非対称逆立ち腕立て伏せ",          Standard(1, 5),  Standard(2, 8),  Standard(2, 10)),
        step(8,  "ハーフ片手逆立ち腕立て伏せ",      Standard(1, 4),  Standard(2, 6),  Standard(2, 8)),
        step(9,  "レバー逆立ち腕立て伏せ",          Standard(1, 3),  Standard(2, 4),  Standard(2, 6)),
        step(10, "片手逆立ち腕立て伏せ",            Standard(1, 1),  Standard(2, 2),  Standard(2, 5)),
    ]
}
