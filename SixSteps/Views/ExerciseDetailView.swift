import SwiftUI

struct ExerciseDetailView: View {
    @EnvironmentObject private var store: Store
    let kind: ExerciseKind

    @State private var loggingStep: Int?

    var body: some View {
        let current = store.currentStep(for: kind)

        List {
            Section {
                CurrentStepCard(kind: kind, number: current) {
                    loggingStep = current
                }
            } header: {
                Text("いまここ")
            } footer: {
                if let note = kind.equipmentNote {
                    Text(note)
                }
            }

            if store.canAdvance(kind) {
                Section {
                    Button {
                        store.advance(kind)
                    } label: {
                        Label("ステップ\(current + 1)へ進む", systemImage: "arrow.up.forward")
                    }
                } footer: {
                    Text("上級の基準を満たした記録が入っている。")
                }
            }

            Section("10段") {
                ForEach(store.steps(for: kind)) { step in
                    StepRow(kind: kind, step: step, isCurrent: step.number == current)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            store.setCurrentStep(step.number, for: kind)
                        }
                }
            }

            let recent = store.logs(for: kind).prefix(5)
            if !recent.isEmpty {
                Section("最近の記録") {
                    ForEach(Array(recent)) { log in
                        LogRow(log: log, showsKind: false)
                    }
                }
            }
        }
        .navigationTitle(kind.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: Binding(
            get: { loggingStep.map { StepNumber(value: $0) } },
            set: { loggingStep = $0?.value }
        )) { wrapper in
            LogSheetView(kind: kind, number: wrapper.value)
        }
    }
}

/// sheet(item:) に渡すための薄い包み。
struct StepNumber: Identifiable {
    let value: Int
    var id: Int { value }
}

private struct CurrentStepCard: View {
    @EnvironmentObject private var store: Store
    let kind: ExerciseKind
    let number: Int
    let onLog: () -> Void

    var body: some View {
        let step = store.step(kind, number)
        let level = store.reachedLevel(kind, number)

        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("ステップ\(number) / 10")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(step.name)
                    .font(.title3.bold())
            }

            VStack(spacing: 8) {
                ForEach(StandardLevel.allCases) { lv in
                    StandardRow(standard: step.standard(lv), level: lv,
                                reached: level.map { store.rankReached($0, atLeast: lv) } ?? false)
                }
            }

            Button(action: onLog) {
                Label("記録する", systemImage: "plus.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.vertical, 6)
    }
}

private struct StandardRow: View {
    let standard: Standard
    let level: StandardLevel
    let reached: Bool

    var body: some View {
        HStack {
            Image(systemName: reached ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(reached ? Theme.color(for: level) : Color.secondary.opacity(0.5))
                .font(.footnote)
            Text(level.label)
                .font(.footnote)
                .frame(width: 32, alignment: .leading)
            Text(standard.label)
                .font(.footnote.monospacedDigit())
            Spacer()
            Text(level.note)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

private struct StepRow: View {
    @EnvironmentObject private var store: Store
    let kind: ExerciseKind
    let step: ProgressionStep
    let isCurrent: Bool

    var body: some View {
        let level = store.reachedLevel(kind, step.number)

        HStack(spacing: 10) {
            Text("\(step.number)")
                .font(.caption.monospacedDigit().bold())
                .foregroundStyle(isCurrent ? Color.white : .secondary)
                .frame(width: 22, height: 22)
                .background(isCurrent ? Theme.accent : Color.secondary.opacity(0.15), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(step.name)
                    .font(.subheadline)
                Text(step.progression.label)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let level {
                Text(level.label)
                    .font(.caption2)
                    .foregroundStyle(Theme.color(for: level))
            }
        }
        .accessibilityElement(children: .contain)
    }
}

extension Store {
    /// 到達した段階が、求める段階に届いているか。
    func rankReached(_ reached: StandardLevel, atLeast wanted: StandardLevel) -> Bool {
        func rank(_ l: StandardLevel) -> Int {
            switch l {
            case .beginner: return 1
            case .intermediate: return 2
            case .progression: return 3
            }
        }
        return rank(reached) >= rank(wanted)
    }
}
