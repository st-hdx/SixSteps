import Foundation
import Combine

/// 端末のなかだけで完結する保存庫。サーバーには何も送らない。
final class Store: ObservableObject {

    @Published private(set) var logs: [WorkoutLog] = []
    /// 種目ごとの現在地(ステップ番号)。進めるかどうかは自分で決める。
    @Published private(set) var currentSteps: [String: Int] = [:]
    /// 本と違っていたときに差し替えた基準。キーは "pushup-5" の形。
    @Published private(set) var overrides: [String: ProgressionStep] = [:]
    /// 選んでいるコース。選んでいなければ nil(一覧に「今日やること」は出ない)。
    @Published private(set) var selectedCourse: CourseKind?

    private let defaults: UserDefaults
    private let logsKey = "logs.v1"
    private let stepsKey = "currentSteps.v1"
    private let overridesKey = "overrides.v1"
    private let courseKey = "selectedCourse.v1"

    /// UIテストから起動したときだけ保存を消す。
    /// 引数名を1文字でも間違えると黙って素通りするので、綴りはここだけに書く。
    static let resetArgument = "-uiTestReset"

    /// 計測の送信だけを止めて、積むところまでは本番と同じに動かす引数。
    /// 「除外が効いていること」を裏返しから確かめるためだけにある
    /// (この引数は `-uiTest` で始めない。始めると下の判定に飲まれて、
    ///  検証したい「積まれる側」まで止まってしまう)。
    static let analyticsDryRunArgument = "-analyticsDryRun"

    /// UIテストからの起動か。**計測を止めるかどうかはこの1箇所だけで決める。**
    /// 他アプリで `-uiTestReset` と `-uitestReset` の1文字違いが黙って素通りし、
    /// UIテストのイベントが本番の集計に混ざった事故があったので、
    /// 正しい綴りの一致に加えて `-uiTest…` で始まる引数は全部テスト扱いにする。
    static var isUITestRun: Bool {
        ProcessInfo.processInfo.arguments.contains {
            $0.caseInsensitiveCompare(resetArgument) == .orderedSame
                || $0.lowercased().hasPrefix("-uitest")
        }
    }

    static var isAnalyticsDryRun: Bool {
        ProcessInfo.processInfo.arguments.contains {
            $0.caseInsensitiveCompare(analyticsDryRunArgument) == .orderedSame
        }
    }

    /// 保存を消してから始めるか。計測の検証用の起動でも、前のテストの記録が
    /// 残っていると件数が読めないので消す。
    static var wantsFreshStore: Bool { isUITestRun || isAnalyticsDryRun }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if Self.wantsFreshStore {
            for key in [logsKey, stepsKey, overridesKey, courseKey] {
                defaults.removeObject(forKey: key)
            }
        }
        load()
    }

    // MARK: - ステップの表

    static func key(_ kind: ExerciseKind, _ number: Int) -> String {
        "\(kind.rawValue)-\(number)"
    }

    /// 基準を差し替えたぶんを反映したステップ一覧。
    func steps(for kind: ExerciseKind) -> [ProgressionStep] {
        ExerciseCatalog.steps(for: kind).map { overrides[Self.key(kind, $0.number)] ?? $0 }
    }

    func step(_ kind: ExerciseKind, _ number: Int) -> ProgressionStep {
        let all = steps(for: kind)
        let clamped = min(max(number, 1), all.count)
        return all[clamped - 1]
    }

    func updateStandards(_ kind: ExerciseKind, _ number: Int,
                         beginner: Standard, intermediate: Standard, progression: Standard) {
        var s = step(kind, number)
        s.beginner = beginner
        s.intermediate = intermediate
        s.progression = progression
        overrides[Self.key(kind, number)] = s
        save()
    }

    func resetStandards(_ kind: ExerciseKind, _ number: Int) {
        overrides.removeValue(forKey: Self.key(kind, number))
        save()
    }

    var hasOverrides: Bool { !overrides.isEmpty }

    func resetAllStandards() {
        overrides.removeAll()
        save()
    }

    // MARK: - コース

    /// コースを選ぶ(nil で選択を外す)。**10段の中身も現在地も動かさない。**
    /// 決めるのは「一覧の先頭に今日のぶんを出すかどうか」だけ。
    func selectCourse(_ course: CourseKind?) {
        selectedCourse = course
        save()
    }

    func isSelected(_ course: CourseKind) -> Bool { selectedCourse == course }

    /// 今日やる種目。**並びはコースが決めたやる順のまま。**
    /// コースを選んでいなければ nil、休みの日は空の配列を返す
    /// (空と nil を同じにすると、休みの日に「今日は休み」を出せない)。
    func todaysPlan(on date: Date = Date(), calendar: Calendar = .current) -> [ExerciseKind]? {
        guard let course = selectedCourse else { return nil }
        return course.schedule[calendar.component(.weekday, from: date)] ?? []
    }

    /// その日にもう記録が入っている種目か。今日のぶんの消し込みに使う。
    func hasLog(_ kind: ExerciseKind, on date: Date = Date(),
                calendar: Calendar = .current) -> Bool {
        let day = calendar.startOfDay(for: date)
        return logs.contains { $0.kind == kind && calendar.startOfDay(for: $0.date) == day }
    }

    // MARK: - 現在地

    func currentStep(for kind: ExerciseKind) -> Int {
        currentSteps[kind.rawValue] ?? 1
    }

    func setCurrentStep(_ number: Int, for kind: ExerciseKind) {
        currentSteps[kind.rawValue] = min(max(number, 1), 10)
        save()
    }

    /// 現在のステップで上級の基準を満たした記録があれば、次に進んでよい。
    func canAdvance(_ kind: ExerciseKind) -> Bool {
        let number = currentStep(for: kind)
        guard number < 10 else { return false }
        return reachedLevel(kind, number) == .progression
    }

    func advance(_ kind: ExerciseKind) {
        setCurrentStep(currentStep(for: kind) + 1, for: kind)
    }

    // MARK: - 記録

    func addLog(kind: ExerciseKind, step number: Int, sets: [Int], date: Date = Date()) {
        let unit = step(kind, number).unit
        logs.append(WorkoutLog(date: date, kind: kind, step: number, sets: sets, unit: unit))
        logs.sort { $0.date > $1.date }
        save()
    }

    func deleteLog(_ log: WorkoutLog) {
        logs.removeAll { $0.id == log.id }
        save()
    }

    func logs(for kind: ExerciseKind) -> [WorkoutLog] {
        logs.filter { $0.kind == kind }
    }

    func logs(for kind: ExerciseKind, step number: Int) -> [WorkoutLog] {
        logs.filter { $0.kind == kind && $0.step == number }
    }

    func lastLog(for kind: ExerciseKind) -> WorkoutLog? {
        logs(for: kind).first
    }

    /// そのステップで到達している最上位の段階。記録が無ければ nil。
    func reachedLevel(_ kind: ExerciseKind, _ number: Int) -> StandardLevel? {
        let s = step(kind, number)
        var best: StandardLevel?
        for log in logs(for: kind, step: number) {
            guard let level = s.reachedLevel(with: log.sets) else { continue }
            if best == nil || rank(level) > rank(best!) { best = level }
        }
        return best
    }

    private func rank(_ level: StandardLevel) -> Int {
        switch level {
        case .beginner: return 1
        case .intermediate: return 2
        case .progression: return 3
        }
    }

    /// 記録した日の数。続いているかを見るための素朴な指標。
    var trainedDayCount: Int {
        Set(logs.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    // MARK: - 保存

    private func load() {
        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: logsKey),
           let decoded = try? decoder.decode([WorkoutLog].self, from: data) {
            logs = decoded.sorted { $0.date > $1.date }
        }
        if let data = defaults.data(forKey: stepsKey),
           let decoded = try? decoder.decode([String: Int].self, from: data) {
            currentSteps = decoded
        }
        if let data = defaults.data(forKey: overridesKey),
           let decoded = try? decoder.decode([String: ProgressionStep].self, from: data) {
            overrides = decoded
        }
        if let raw = defaults.string(forKey: courseKey) {
            selectedCourse = CourseKind(rawValue: raw)
        }
    }

    private func save() {
        let encoder = JSONEncoder()
        if let data = try? encoder.encode(logs) { defaults.set(data, forKey: logsKey) }
        if let data = try? encoder.encode(currentSteps) { defaults.set(data, forKey: stepsKey) }
        if let data = try? encoder.encode(overrides) { defaults.set(data, forKey: overridesKey) }
        // nil を set(_:forKey:) に渡すと型が Any? に落ちて警告になるので、消すときは removeObject
        if let course = selectedCourse {
            defaults.set(course.rawValue, forKey: courseKey)
        } else {
            defaults.removeObject(forKey: courseKey)
        }
    }
}
