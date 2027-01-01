import Foundation

/// おすすめのコース（1週間の組み方）。
///
/// 10段の中身は変えない。**どの曜日に、どの種目を、どの順でやるかだけを決める。**
/// 6種目×10段あるぶん「結局いつ何をやればいいのか」が分からないまま1種目だけ記録して
/// 終わる人がいるので、曜日まで決め打ちにした組み方を3つ置く。
///
/// **この3つは特定の本やプログラムの週割りではない。** 次の4つだけから機械的に決めている。
///   1. 押す（腕立て・逆立ち腕立て）・引く（懸垂）・脚（スクワット）・体幹（レッグレイズ）・
///      背中（ブリッジ）を、同じ日に偏らせない
///   2. 同じ系統が2日続けて来ない（あいだに最低1日はさむ）
///   3. 1日に入れる種目は2つまで（1回20分を超えない量に収める）
///   4. 並びは上から順にやる量が増える（週2日 → 週3日 → 週6日）
enum CourseKind: String, Codable, CaseIterable, Identifiable {
    /// 週2日・4種目。自重トレーニングが初めての人向け。
    case starter = "starter"
    /// 週3日・6種目。週2日に慣れた人向け。
    case fullWeek = "full_week"
    /// 週6日・1日1種目。毎日やりたい人向け。
    case daily = "daily"

    var id: String { rawValue }

    /// 計測に載せる識別子。表示名を送ると言語ごとに別のコースとして集計されてしまう。
    var analyticsID: String { rawValue }

    // MARK: - 曜日
    //
    // 番号は Calendar と同じ（1=日曜 … 7=土曜）。**アプリ内で曜日の数字を直に書くのはここだけ。**
    // 並べ替えも曜日名も、この番号から引く。

    private static let sunday = 1
    private static let monday = 2
    private static let tuesday = 3
    private static let wednesday = 4
    private static let thursday = 5
    private static let friday = 6
    private static let saturday = 7

    /// 曜日ごとにやる種目。**配列の並びがそのままやる順**（先に力の要る種目、あとに体幹・背中）。
    /// 書いていない曜日は休み。
    var schedule: [Int: [ExerciseKind]] {
        switch self {
        case .starter:
            // 中3日あけて2日だけ。押す・体幹の日と、引く・脚の日に分ける。
            // 器具が要る段（懸垂のステップ4以降）まではまだ間があるので、4種目とも床でできる。
            return [Self.monday: [.pushup, .legRaise],
                    Self.thursday: [.pullup, .squat]]
        case .fullWeek:
            // 1日おき。ブリッジと逆立ち系を足して6種目すべてを1週で回す。
            return [Self.monday: [.pushup, .legRaise],
                    Self.wednesday: [.pullup, .squat],
                    Self.friday: [.handstandPushup, .bridge]]
        case .daily:
            // 押す種目（腕立て＝月、逆立ち腕立て＝金）のあいだが3日ずつ空くように並べた。
            // 日曜だけ休み。
            return [Self.monday: [.pushup],
                    Self.tuesday: [.legRaise],
                    Self.wednesday: [.pullup],
                    Self.thursday: [.squat],
                    Self.friday: [.handstandPushup],
                    Self.saturday: [.bridge]]
        }
    }

    /// 1週間ぶんの並び。**端末のロケールの週初めから7日ぶん**返す。
    /// 日曜始まりで固定すると、月曜始まりの地域で「休みが先頭に2日」のような読みにくい並びになる。
    func week(calendar: Calendar = .current) -> [CourseDay] {
        let plan = schedule
        let first = calendar.firstWeekday
        return (0..<7).map { offset in
            let weekday = (first - 1 + offset) % 7 + 1
            return CourseDay(weekday: weekday, kinds: plan[weekday] ?? [])
        }
    }

    /// 今日より後で、次にやる日の曜日番号。休みの日に「次はいつか」を出すために使う。
    func nextTrainingWeekday(after weekday: Int) -> Int? {
        let plan = schedule
        for offset in 1...7 {
            let next = (weekday - 1 + offset) % 7 + 1
            if plan[next] != nil { return next }
        }
        return nil
    }

    /// やる日の数（休みは 7 からの引き算で出す）。
    var trainingDayCount: Int { schedule.count }
    var restDayCount: Int { 7 - trainingDayCount }

    /// 1日に入れる種目の数。今は全コースで日ごとに同じなので、いちばん多い日で代表させる。
    var exercisesPerDay: Int { schedule.values.map(\.count).max() ?? 0 }

    // MARK: - 表示

    var nameKey: String {
        switch self {
        case .starter: return "course_starter_name"
        case .fullWeek: return "course_full_name"
        case .daily: return "course_daily_name"
        }
    }

    /// 「初心者向け」「週2日に慣れたら」。どれを選ぶかの目印。
    var audienceKey: String {
        switch self {
        case .starter: return "course_starter_audience"
        case .fullWeek: return "course_full_audience"
        case .daily: return "course_daily_audience"
        }
    }

    /// なぜこの組み方なのかの説明。
    var rationaleKey: String {
        switch self {
        case .starter: return "course_starter_why"
        case .fullWeek: return "course_full_why"
        case .daily: return "course_daily_why"
        }
    }

    var displayName: String { NSLocalizedString(nameKey, comment: "") }
    var audience: String { NSLocalizedString(audienceKey, comment: "") }
    var rationale: String { NSLocalizedString(rationaleKey, comment: "") }

    var symbol: String {
        switch self {
        case .starter: return "1.circle"
        case .fullWeek: return "2.circle"
        case .daily: return "3.circle"
        }
    }

    /// 「週2日・休み5日」。値が入る文なので String(format:) を通す。
    var daysSummary: String {
        String(format: NSLocalizedString("course_days_summary", comment: ""),
               trainingDayCount, restDayCount)
    }

    /// 「1日2種目」。1と2で文が変わる言語があるので、キーを分ける。
    var perDaySummary: String {
        NSLocalizedString(exercisesPerDay <= 1 ? "course_per_day_one" : "course_per_day_two",
                          comment: "")
    }
}

/// コースの1日。`kinds` が空の日は休み。
struct CourseDay: Identifiable {
    /// Calendar と同じ曜日番号（1=日曜 … 7=土曜）。
    let weekday: Int
    /// やる種目。**並びがそのままやる順。**
    let kinds: [ExerciseKind]

    var id: Int { weekday }
    var isRest: Bool { kinds.isEmpty }

    /// 「月」「Mon」。
    var shortName: String { WeekdayNames.short(weekday) }
    /// 週の帯に出す1文字（日本語は「月」、英語は「M」）。
    var initial: String { WeekdayNames.initial(weekday) }
}

/// 曜日名。**固定の配列は持たない。** 言語を足したときに必ず書き忘れるので、
/// 履歴の日付と同じく端末のロケールから引く。
enum WeekdayNames {
    static func short(_ weekday: Int) -> String {
        symbol(from: formatter.shortStandaloneWeekdaySymbols, weekday)
    }

    static func initial(_ weekday: Int) -> String {
        symbol(from: formatter.veryShortStandaloneWeekdaySymbols, weekday)
    }

    /// 「木曜日」「Thursday」。文のなかに入れるのはこちら。
    static func full(_ weekday: Int) -> String {
        symbol(from: formatter.standaloneWeekdaySymbols, weekday)
    }

    private static func symbol(from symbols: [String]?, _ weekday: Int) -> String {
        guard let symbols, weekday >= 1, weekday <= symbols.count else { return "" }
        return symbols[weekday - 1]
    }

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale.current
        return f
    }()
}
