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
                    Text("現在地は自分で決める。上級の基準を満たした記録が入ると、次のステップへ進む案内が出る。")
                }

                if store.trainedDayCount > 0 {
                    Section {
                        LabeledContent("記録した日数", value: "\(store.trainedDayCount)日")
                    }
                }
            }
            .navigationTitle("6種目10段")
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
                    .accessibilityLabel("設定")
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
                Text(kind.name)
                    .font(.headline)
                Spacer()
                if store.canAdvance(kind) {
                    Text("次へ")
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.18), in: Capsule())
                        .foregroundStyle(.green)
                }
            }

            Text("ステップ\(number)　\(step.name)")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                Circle()
                    .fill(Theme.color(for: level))
                    .frame(width: 7, height: 7)
                Text(level.map { "\($0.label)まで到達" } ?? "まだ記録なし")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .contain)
    }
}
