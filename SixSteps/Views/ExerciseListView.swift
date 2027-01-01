import SwiftUI

struct ExerciseListView: View {
    @EnvironmentObject private var store: Store
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            List {
                // コースを選んでいる人には、6種目の前に今日のぶんだけ出す。
                // 選んでいなければ何も足さない(これまでどおりの一覧のまま)。
                if let course = store.selectedCourse {
                    TodaySection(course: course)
                }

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

/// 今日やること。コースが決めた順のまま並べ、**休みの日は休みと書く。**
/// 行を出さずに畳むと、休みの日に「何も無い＝壊れている」と読まれる。
private struct TodaySection: View {
    @EnvironmentObject private var store: Store
    let course: CourseKind

    var body: some View {
        let plan = store.todaysPlan() ?? []

        Section {
            if plan.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Label("today_rest", systemImage: "moon.zzz")
                        .font(.subheadline)
                    if let next = course.nextTrainingWeekday(after: Calendar.current.component(.weekday, from: Date())) {
                        Text(Formats.nextTrainingDay(next))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
            } else {
                ForEach(Array(plan.enumerated()), id: \.offset) { index, kind in
                    NavigationLink(value: kind) {
                        TodayRow(kind: kind, order: index + 1, total: plan.count)
                    }
                }
            }
        } header: {
            Text("today_section")
        } footer: {
            Text(Formats.todayFooter(course))
        }
    }
}

private struct TodayRow: View {
    @EnvironmentObject private var store: Store
    let kind: ExerciseKind
    let order: Int
    let total: Int

    var body: some View {
        let number = store.currentStep(for: kind)
        let step = store.step(kind, number)
        let done = store.hasLog(kind)

        HStack(spacing: 10) {
            Image(systemName: kind.symbol)
                .foregroundStyle(Theme.accent)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(Formats.dayOrder(order, total: total, name: kind.displayName))
                    .font(.subheadline)
                Text(Formats.stepWithName(number, step))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            // 今日ぶんの記録が入っている種目に印を付ける。消すのではなく残す
            // (もう一度やる人がいるし、消すと「今日やること」が空になってしまう)
            if done {
                Label("today_done", systemImage: "checkmark.circle.fill")
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.green)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .contain)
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

    /// 1日に2種目ある日だけ、やる順の番号を付ける。
    static func dayOrder(_ order: Int, total: Int, name: String) -> String {
        guard total > 1 else { return name }
        return String(format: NSLocalizedString("course_day_order", comment: ""), order, name)
    }

    /// 「次にやるのは木曜日。」
    static func nextTrainingDay(_ weekday: Int) -> String {
        let name = WeekdayNames.full(weekday)
        return String(format: NSLocalizedString("today_next_day", comment: ""), name)
    }

    /// 「はじめの4種目のメニュー。変えるときはコースのタブから。」
    static func todayFooter(_ course: CourseKind) -> String {
        let name = course.displayName
        return String(format: NSLocalizedString("today_footer", comment: ""), name)
    }

    static func reachedLevel(_ level: StandardLevel?) -> String {
        guard let level else { return NSLocalizedString("no_logs_yet", comment: "") }
        let label = level.label
        return String(format: NSLocalizedString("reached_level", comment: ""), label)
    }
}
