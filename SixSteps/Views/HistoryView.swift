import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var store: Store

    var body: some View {
        NavigationStack {
            List {
                ForEach(groupedKeys, id: \.self) { day in
                    Section(dayLabel(day)) {
                        ForEach(grouped[day] ?? []) { log in
                            LogRow(log: log, showsKind: true)
                        }
                        .onDelete { offsets in
                            for i in offsets {
                                if let log = grouped[day]?[i] { store.deleteLog(log) }
                            }
                        }
                    }
                }
            }
            .navigationTitle("history_title")
            .overlay {
                if store.logs.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("history_empty")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var grouped: [Date: [WorkoutLog]] {
        Dictionary(grouping: store.logs) { Calendar.current.startOfDay(for: $0.date) }
    }

    private var groupedKeys: [Date] {
        grouped.keys.sorted(by: >)
    }

    /// 日付の見出し。書式そのものが言語で変わるので、固定の "M月d日(E)" ではなく
    /// 端末のロケールから組み立てる(英語なら "Mon, Dec 30")。
    private func dayLabel(_ date: Date) -> String {
        Self.dayFormatter.string(from: date)
    }

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale.current
        f.setLocalizedDateFormatFromTemplate("MMMdE")
        return f
    }()
}

struct LogRow: View {
    let log: WorkoutLog
    let showsKind: Bool

    var body: some View {
        HStack(spacing: 10) {
            if showsKind {
                Image(systemName: log.kind.symbol)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 22)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                Text(log.setsLabel)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(String(format: NSLocalizedString("history_total", comment: ""), log.total))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .contain)
    }

    private var title: String {
        guard showsKind else {
            return String(format: NSLocalizedString("history_row_step", comment: ""), log.step)
        }
        // String(format:) にインラインの ?? や三項を混ぜない。先に変数で受ける。
        let name = log.kind.displayName
        return String(format: NSLocalizedString("history_row_kind_step", comment: ""), name, log.step)
    }
}
