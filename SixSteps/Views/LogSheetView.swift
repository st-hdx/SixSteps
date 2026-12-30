import SwiftUI

struct LogSheetView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss

    let kind: ExerciseKind
    let number: Int

    @State private var sets: [Int] = []
    @State private var date = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(sets.indices, id: \.self) { i in
                        Stepper(value: Binding(
                            get: { sets[i] },
                            set: { sets[i] = max(0, $0) }
                        ), in: 0...300, step: stepWidth) {
                            HStack {
                                Text(String(format: NSLocalizedString("set_index", comment: ""), i + 1))
                                    .font(.subheadline)
                                Spacer()
                                Text(unit.formatted(sets[i]))
                                    .font(.body.monospacedDigit().bold())
                            }
                        }
                    }
                    .onDelete { sets.remove(atOffsets: $0) }

                    Button {
                        sets.append(sets.last ?? defaultValue)
                    } label: {
                        Label("add_set", systemImage: "plus")
                    }
                } header: {
                    Text(Formats.stepWithName(number, step))
                } footer: {
                    Text(logFooter)
                }

                Section {
                    // 未来の日付は選ばせない。履歴の先頭に居座り、
                    // 「記録した日数」にも数えられてしまう。
                    DatePicker("log_date", selection: $date, in: ...Date(),
                               displayedComponents: .date)
                }

                if let reached = step.reachedLevel(with: sets) {
                    Section {
                        Label(reachedNote(reached), systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Theme.color(for: reached))
                            .font(.subheadline)
                    }
                }
            }
            .navigationTitle("log_title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("save") {
                        let entered = sets.filter { $0 > 0 }
                        if !entered.isEmpty {
                            store.addLog(kind: kind, step: number, sets: entered, date: date)
                            Analytics.shared.track(AnalyticsEvent.logSaved, [
                                "exercise": kind.analyticsID,
                                "step": "\(number)",
                                "level": step.reachedLevel(with: entered)?.rawValue ?? "none",
                            ])
                            ReviewPrompt.recordLogSaved(totalLogs: store.logs.count)
                        }
                        dismiss()
                    }
                    .disabled(sets.allSatisfy { $0 == 0 })
                }
            }
            .onAppear {
                guard sets.isEmpty else { return }
                // 前回やった内容をそのまま出す。初回は初級の基準から。
                // (上級の基準で埋めると、初日に50回から減らす操作になる)
                if let last = store.logs(for: kind, step: number).first, !last.sets.isEmpty {
                    sets = last.sets
                } else {
                    sets = Array(repeating: step.beginner.value, count: max(1, step.beginner.sets))
                }
            }
        }
    }

    private var step: ProgressionStep { store.step(kind, number) }
    private var unit: StandardUnit { step.unit }
    private var stepWidth: Int { unit == .seconds ? 5 : 1 }

    /// 「セットを足す」で入る値。直前のセットに合わせる。
    private var defaultValue: Int {
        sets.last ?? step.beginner.value
    }

    private var logFooter: String {
        let target = step.progression.label
        return String(format: NSLocalizedString("log_footer", comment: ""), target)
    }

    private func reachedNote(_ level: StandardLevel) -> String {
        let label = level.label
        return String(format: NSLocalizedString("reached_in_this_log", comment: ""), label)
    }
}
