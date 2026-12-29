import SwiftUI

struct ExerciseListView: View {
    @EnvironmentObject private var store: Store
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(ExerciseKind.allCases) { kind in
                        NavigationLink(value: kind) {
                            ExerciseRow(kind: kind)
                        }
                    }
                } footer: {
                    Text("list_footer")
                }

                if store.trainedDayCount > 0 {
                    Section {
                        LabeledContent("trained_days",
                                       value: String(format: NSLocalizedString("trained_days_value", comment: ""),
                                                     store.trainedDayCount))
                    }
                }
            }
            .navigationTitle("list_title")
            .navigationDestination(for: ExerciseKind.self) { kind in
                ExerciseDetailView(kind: kind)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("settings_button")
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }
}

private struct ExerciseRow: View {
    @EnvironmentObject private var store: Store
    let kind: ExerciseKind

    var body: some View {
        let number = store.currentStep(for: kind)
        let step = store.step(kind, number)
        let level = store.reachedLevel(kind, number)

        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Image(systemName: kind.symbol)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 24)
                Text(kind.displayName)
                    .font(.headline)
                Spacer()
                if store.canAdvance(kind) {
                    Text("badge_next")
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.18), in: Capsule())
                        .foregroundStyle(.green)
                }
            }

            Text(Formats.stepWithName(number, step))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                Circle()
                    .fill(Theme.color(for: level))
                    .frame(width: 7, height: 7)
                Text(Formats.reachedLevel(level))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .contain)
    }
}

/// 文字列に値を差し込む表示。
///
/// **`Text("ステップ\(n)")` のように LocalizedStringKey へ補間を書くと、
/// キーが `%@` になって翻訳が引けなくなる。** 値が入る文は必ずここを通し、
/// `String(format:)` + `NSLocalizedString` で組む。
enum Formats {
    static func stepWithName(_ number: Int, _ step: ProgressionStep) -> String {
        // String(format:) にインラインの ?? を渡すと 0 になる。先に受けてから渡す。
        let name = step.displayName
        return String(format: NSLocalizedString("step_with_name", comment: ""), number, name)
    }

    static func reachedLevel(_ level: StandardLevel?) -> String {
        guard let level else { return NSLocalizedString("no_logs_yet", comment: "") }
        let label = level.label
        return String(format: NSLocalizedString("reached_level", comment: ""), label)
    }
}
