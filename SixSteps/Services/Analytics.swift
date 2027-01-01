import Foundation
import UIKit
import StoreKit

/// 使われ方の計測。知りたいのは「入れた人が記録を続けるか」「段を上がれるか」だけなので、
/// イベントは6つしか送らない
/// (app_open / log_saved / step_advanced / rate_tapped / course_viewed / course_selected)。
/// 課金が無いアプリなので paywall 系は持たない。
///
/// 送るのはイベント名と列挙値(種目・ステップ番号・到達段階)だけで、
/// **記録の中身(セットごとの回数・日付)や、直した基準の値は一切送らない**。
/// 端末の識別は、インストール時に作ったランダムなUUIDだけ(広告IDやIDFVは使わない)。
///
/// 送り先はIkigai Finder用に作ったCloudflare Workerに相乗りで、`app` パラメータで区別する
/// (D1の events テーブルに app='sixsteps' で入る)。アプリごとにSaaSを足さないための方針。
@MainActor
final class Analytics {
    static let shared = Analytics()

    private let endpoint = URL(string: "https://ikigai-proxy.shinya-takayanagi-h4s.workers.dev/event")!
    private let appName = "sixsteps"

    private var queue: [Event] = []
    /// 送信中のぶん。端末への書き出しは queue と合わせて行う。
    /// これを別に持たないと、送信中に積まれたイベントが控えを上書きして消す。
    private var inFlight: [Event] = []
    private var isFlushing = false
    private var consecutiveFailures = 0

    /// UIテストからの起動では、積むところから何もしない。
    private let isDisabledForTestRun: Bool
    /// 送信だけ止めて、積むところまでは本番と同じに動かす状態(除外の検証用)。
    private let isDryRun: Bool
    /// 送信が続けて失敗したので諦めた。
    private var hasGivenUp = false
    /// 最後に積んだイベントの中身。DEBUGの診断行とUIテストだけが読む。
    private var lastEvent = "-"

    private let failureLimit = 3
    private let batchSize = 10

    private struct Event: Codable {
        let name: String
        let params: [String: String]
        let at: String
    }

    /// 未送信のイベントを置く場所。アプリが終了しても消えないようにする。
    private static let pendingKey = "analytics_pending_events"

    private init() {
        // 除外の綴りは Store.isUITestRun ただ1箇所。ここで文字列を書き直さない
        // (他アプリで -uiTestReset と -uitestReset の1文字違いが黙って素通りし、
        //  UIテストのイベントが本番の集計に混ざった)。
        isDisabledForTestRun = Store.isUITestRun
        isDryRun = Store.isAnalyticsDryRun

        guard !isDisabledForTestRun else { return }

        // 前回の起動で送りきれなかったぶんを引き継ぐ。
        // これが無いと、バックグラウンドに回らずに終了したセッションの記録が丸ごと消える。
        if !isDryRun,
           let data = UserDefaults.standard.data(forKey: Self.pendingKey),
           let saved = try? JSONDecoder().decode([Event].self, from: data) {
            queue = saved
            UserDefaults.standard.removeObject(forKey: Self.pendingKey)
        }

        // didEnterBackground だけだと、ホームに戻さず落とされた場合に間に合わない。
        // 先に飛ぶ willResignActive でも書き出しておく。
        for name in [UIApplication.willResignActiveNotification,
                     UIApplication.didEnterBackgroundNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                Task { @MainActor in
                    Analytics.shared.persistQueue()
                    Analytics.shared.flush()
                }
            }
        }
    }

    // MARK: - 状態(DEBUGの診断行が読む)

    /// 送る状態か。UIテストからの起動と、送信を諦めたあとは false。
    var isSending: Bool { !isDisabledForTestRun && !isDryRun && !hasGivenUp }
    /// まだ送れていないイベントの数。
    var queuedCount: Int { queue.count + inFlight.count }

    /// 最後に積んだイベント。"log_saved exercise=pushup level=beginner step=1" の形。
    /// 積んでいなければ "-"(UIテストからの起動では最後まで "-" のまま)。
    var lastEventSummary: String { lastEvent }

    /// 診断行に出す状態。DEBUGの画面とUIテストだけが読む。
    ///   off     … UIテストからの起動。積みもしないので送りようがない
    ///   dryrun  … 積むところまでは本番と同じ。送信だけ止めている
    ///   sending … 本番の動き
    ///   gaveup  … 送信が続けて失敗したので諦めた
    var diagnosticsState: String {
        if isDisabledForTestRun { return "off" }
        if isDryRun { return "dryrun" }
        return hasGivenUp ? "gaveup" : "sending"
    }

    // MARK: - 記録

    /// 送信待ちのイベントを端末に書き出す。送信が済めば捨てる。
    private func persistQueue() {
        guard !isDisabledForTestRun, !isDryRun else { return }
        let pending = inFlight + queue
        guard !pending.isEmpty, let data = try? JSONEncoder().encode(pending) else {
            UserDefaults.standard.removeObject(forKey: Self.pendingKey)
            return
        }
        UserDefaults.standard.set(data, forKey: Self.pendingKey)
    }

    func track(_ name: String, _ params: [String: String] = [:]) {
        guard !isDisabledForTestRun, !hasGivenUp else { return }

        queue.append(Event(name: name, params: params, at: Self.timestamp.string(from: Date())))
        lastEvent = ([name] + params.keys.sorted().map { "\($0)=\(params[$0] ?? "")" })
            .joined(separator: " ")

        // 積んだ時点で書き出す。非アクティブ化を待つと、保存した直後に
        // アプリを落とされたときに log_saved が消える。
        persistQueue()

        if queue.count >= batchSize {
            flush()
        }
    }

    // MARK: - 送信

    func flush() {
        guard isSending, !isFlushing, !queue.isEmpty else { return }

        let batch = queue
        queue = []
        inFlight = batch
        isFlushing = true

        Task {
            let succeeded = await send(batch)
            await MainActor.run {
                self.isFlushing = false
                self.inFlight = []
                if succeeded {
                    self.consecutiveFailures = 0
                    // 送信中に積まれたぶんだけが残る。無ければここで控えも消える。
                    self.persistQueue()
                    if !self.queue.isEmpty { self.flush() }
                } else {
                    self.consecutiveFailures += 1
                    if self.consecutiveFailures >= self.failureLimit {
                        // ここまで来たら諦める。溜め続けてメモリを食うより欠測を受け入れる。
                        self.hasGivenUp = true
                        self.queue = []
                        UserDefaults.standard.removeObject(forKey: Self.pendingKey)
                    } else {
                        // 一度の失敗で捨てない。戻して次の機会に送り直す。
                        self.queue = batch + self.queue
                        self.persistQueue()
                    }
                }
            }
        }
    }

    private func send(_ batch: [Event]) async -> Bool {
        let payload = Payload(
            installID: Self.installID,
            app: appName,
            appVersion: Self.appVersion,
            language: Self.language,
            events: batch
        )

        guard let body = try? JSONEncoder().encode(payload) else { return false }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        request.timeoutInterval = 10

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return false }
            return (200..<300).contains(http.statusCode)
        } catch {
            return false
        }
    }

    private struct Payload: Encodable {
        let installID: String
        let app: String
        let appVersion: String
        let language: String
        let events: [Event]
    }

    // MARK: - 端末側の値

    private static let installID: String = {
        let key = "analytics_install_id"
        if let existing = UserDefaults.standard.string(forKey: key) {
            return existing
        }
        let generated = UUID().uuidString
        UserDefaults.standard.set(generated, forKey: key)
        return generated
    }()

    private static let appVersion: String = {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }()

    private static let language: String = {
        Locale.current.language.languageCode?.identifier ?? "?"
    }()

    private static let timestamp: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()
}

// MARK: - イベント名

enum AnalyticsEvent {
    static let appOpen = "app_open"
    /// 記録を保存した。params: ["exercise": 種目, "step": "1"〜"10", "level": 到達段階 or "none"]
    static let logSaved = "log_saved"
    /// 次の段へ進んだ。params: ["exercise": 種目, "step": 進んだ先のステップ番号]
    static let stepAdvanced = "step_advanced"
    /// App Storeのレビュー入力を開いた。
    static let rateTapped = "rate_tapped"
    /// おすすめのコースを開いた。params: ["course": コースの識別子]
    static let courseViewed = "course_viewed"
    /// コースを選んだ/やめた。params: ["course": コースの識別子 or "none"]
    /// **開いた数と選んだ数の差が、コースが選ばれているかどうかの判定になる。**
    static let courseSelected = "course_selected"
}

// MARK: - レビュー依頼

/// OS標準のレビュー依頼(アプリを離れずにその場で星を付けられる)。
///
/// 出す回数はOSが年3回までに絞るので、こちらが決めるのは「いつ出すか」だけ。
/// このアプリで嬉しいのは記録が溜まっていくことなので、**記録の件数**を節目にする。
/// 初回から出すと何も分からないまま閉じられるので、5件目まで待つ。
enum ReviewPrompt {
    /// 記録の件数がこの数に達したときだけ出す。
    private static let milestones: Set<Int> = [5, 20, 60]
    private static let shownKey = "reviewPromptShownCounts"

    /// 記録を保存した直後に、その時点の総件数を渡して呼ぶ。
    static func recordLogSaved(totalLogs count: Int) {
        guard !isSuppressed else { return }
        guard milestones.contains(count) else { return }

        let defaults = UserDefaults.standard
        var shown = Set(defaults.array(forKey: shownKey) as? [Int] ?? [])
        guard !shown.contains(count) else { return }
        shown.insert(count)
        defaults.set(Array(shown).sorted(), forKey: shownKey)

        // すぐ被せると不意打ちになるので、保存した画面が閉じてから出す。
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            Task { @MainActor in requestSystemReview() }
        }
    }

    /// OS標準の評価ダイアログ。出すかどうかの最終判断はOS側。
    @MainActor
    static func requestSystemReview() {
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
        else { return }
        AppStore.requestReview(in: scene)
    }

    /// テスト中は出さない。ダイアログが画面を覆って以降の操作が届かなくなる。
    private static var isSuppressed: Bool {
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return true }
        return Store.isUITestRun || Store.isAnalyticsDryRun
    }

    /// 設定の「レビューを書く」が開く先。
    ///
    /// App Store ID。2026-12-30にASCへ登録して採番された。
    /// 空にするとレビューリンクは出さず、OS標準のダイアログにフォールバックする
    /// (押しても何も起きないボタンにはしない)。
    static let appStoreID = "6853864576"

    static var writeReviewURL: URL? {
        guard !appStoreID.isEmpty else { return nil }
        return URL(string: "https://apps.apple.com/app/id\(appStoreID)?action=write-review")
    }

    /// 設定の「レビューを書く」から呼ぶ。App Store IDがあればストアのレビュー入力を開き、
    /// 無ければOS標準のダイアログを出す。
    @MainActor
    static func openWriteReview() {
        if let url = writeReviewURL {
            UIApplication.shared.open(url)
        } else {
            requestSystemReview()
        }
    }
}
