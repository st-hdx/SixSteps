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
                            Label(kind.name, systemImage: kind.symbol)
                        }
                    }
                } header: {
                    Text("基準を直す")
                } footer: {
                    Text("初期値は目安として入れてあるだけで、本の表そのものではない。手元の本と違っていたらここで直す。")
                }

                if store.hasOverrides {
                    Section {
                        Button("直した基準を全部もとに戻す", role: .destructive) {
                            store.resetAllStandards()
                        }
                    }
                }

                Section {
                    LabeledContent("記録した日数", value: "\(store.trainedDayCount)日")
                    LabeledContent("記録の件数", value: "\(store.logs.count)件")
                } footer: {
                    Text("記録はこの端末のなかだけに保存される。どこにも送らない。")
                }
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: ExerciseKind.self) { kind in
                StandardEditorList(kind: kind)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }
}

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
                        Text("ステップ\(step.number)　\(step.name)")
                            .font(.subheadline)
                        Text(step.progression.label)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(kind.name)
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
                Button("このステップをもとに戻す", role: .destructive) {
                    store.resetStandards(kind, number)
                    load(force: true)
                }
            }
        }
        .navigationTitle("ステップ\(number)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("保存") {
                    store.updateStandards(kind, number,
                                          beginner: beginner,
                                          intermediate: intermediate,
                                          progression: progression)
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
                Text("セット数")
                Spacer()
                Text("\(standard.sets)")
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        Stepper(value: $standard.value, in: 1...300, step: standard.unit == .seconds ? 5 : 1) {
            HStack {
                Text(standard.unit == .seconds ? "秒数" : "回数")
                Spacer()
                Text("\(standard.value)\(standard.unit.suffix)")
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}
