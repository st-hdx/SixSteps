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
            .navigationTitle("履歴")
            .overlay {
                if store.logs.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("まだ記録がない")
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

    private func dayLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M月d日(E)"
        return f.string(from: date)
    }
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
                Text(showsKind ? "\(log.kind.name)　ステップ\(log.step)" : "ステップ\(log.step)")
                    .font(.subheadline)
                Text(log.setsLabel)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("計\(log.total)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .contain)
    }
}
