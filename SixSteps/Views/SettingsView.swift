import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(ExerciseKind.allCases) { kind in
                        NavigationLink(value: kind) {
                            Label(kind.displayName, systemImage: kind.symbol)
                        }
                    }
                } header: {
                    Text("settings_section_standards")
                } footer: {
                    Text("settings_standards_footer")
                }

                if store.hasOverrides {
                    Section {
                        Button(role: .destructive) {
                            store.resetAllStandards()
                        } label: {
                            Text("settings_reset_all")
                        }
                    }
                }

                Section {
                    LabeledContent("trained_days",
                                   value: String(format: NSLocalizedString("trained_days_value", comment: ""),
                                                 store.trainedDayCount))
                    LabeledContent("settings_log_count",
                                   value: String(format: NSLocalizedString("settings_log_count_value", comment: ""),
                                                 store.logs.count))
                } footer: {
                    Text("settings_privacy_footer")
                }

                Section {
                    // 検索結果では星の数が最初に目に入る。OS標準のダイアログは
                    // 出るかどうかをAppleが決めるので、自分で書きに行ける入口も置く。
                    Button {
                        Analytics.shared.track(AnalyticsEvent.rateTapped)
                        ReviewPrompt.openWriteReview()
                    } label: {
                        Label("settings_rate", systemImage: "star")
                    }
                } header: {
                    Text("settings_section_about")
                }

                #if DEBUG
                AnalyticsDiagnosticsSection()
                #endif
            }
            .navigationTitle("settings_title")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: ExerciseKind.self) { kind in
                StandardEditorList(kind: kind)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("settings_close") { dismiss() }
                }
            }
        }
    }
}

#if DEBUG
/// 計測が送る状態かどうかを画面から読めるようにする。**DEBUGビルドにしか入らない。**
///
/// UIテストからの除外は「送っていないこと」なので、画面にも通信にも何も現れず、
/// 壊れても気づけない(他アプリで引数の1文字違いが黙って素通りし、UIテストの
/// イベントが本番の集計に混ざった)。ここを読む形にしておけば、
/// 除外が効いているかどうかをUIテストから判定できる。
private struct AnalyticsDiagnosticsSection: View {
    var body: some View {
        Section {
            // identifier は付けない。コンテナに付けると子が個別に引けなくなるので、
            // テストからは文字列そのもの("analytics=off")で探す。
            Text(verbatim: "analytics=\(Analytics.shared.diagnosticsState)")
            Text(verbatim: "queued=\(Analytics.shared.queuedCount)")
            Text(verbatim: "last=\(Analytics.shared.lastEventSummary)")
        } header: {
            Text(verbatim: "DEBUG")
        } footer: {
            Text(verbatim: "Debug build only. off = nothing is queued, so nothing can be sent.")
        }
    }
}
#endif

private struct StandardEditorList: View {
    @EnvironmentObject private var store: Store
    let kind: ExerciseKind

    var body: some View {
        List {
            ForEach(store.steps(for: kind)) { step in
                NavigationLink {
                    StandardEditor(kind: kind, number: step.number)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Formats.stepWithName(step.number, step))
                            .font(.subheadline)
                        Text(step.progression.label)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(kind.displayName)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct StandardEditor: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    let kind: ExerciseKind
    let number: Int

    @State private var beginner = Standard(1, 10)
    @State private var intermediate = Standard(2, 20)
    @State private var progression = Standard(3, 30)
    @State private var loaded = false

    var body: some View {
        Form {
            ForEach(StandardLevel.allCases) { level in
                Section(level.label) {
                    StandardFields(standard: binding(for: level))
                }
            }

            Section {
                Button(role: .destructive) {
                    store.resetStandards(kind, number)
                    load(force: true)
                } label: {
                    Text("settings_reset_step")
                }
            }
        }
        .navigationTitle(String(format: NSLocalizedString("step_number_title", comment: ""), number))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("save") {
                    // 既定値と同じ内容なら「直した」として残さない。
                    // もとに戻した直後に保存すると、中身が既定値のままの差し替えが
                    // 作られてしまい、「直した基準がある」と出続ける。
                    let base = ExerciseCatalog.steps(for: kind)[number - 1]
                    if beginner == base.beginner
                        && intermediate == base.intermediate
                        && progression == base.progression {
                        store.resetStandards(kind, number)
                    } else {
                        store.updateStandards(kind, number,
                                              beginner: beginner,
                                              intermediate: intermediate,
                                              progression: progression)
                    }
                    dismiss()
                }
            }
        }
        .onAppear { load(force: false) }
    }

    private func binding(for level: StandardLevel) -> Binding<Standard> {
        switch level {
        case .beginner: return $beginner
        case .intermediate: return $intermediate
        case .progression: return $progression
        }
    }

    private func load(force: Bool) {
        guard force || !loaded else { return }
        let s = store.step(kind, number)
        beginner = s.beginner
        intermediate = s.intermediate
        progression = s.progression
        loaded = true
    }
}

private struct StandardFields: View {
    @Binding var standard: Standard

    var body: some View {
        Stepper(value: $standard.sets, in: 1...10) {
            HStack {
                Text("standard_sets")
                Spacer()
                Text("\(standard.sets)")
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        Stepper(value: $standard.value, in: 1...300, step: standard.unit == .seconds ? 5 : 1) {
            HStack {
                Text(LocalizedStringKey(standard.unit.editorTitleKey))
                Spacer()
                Text(standard.unit.formatted(standard.value))
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}
