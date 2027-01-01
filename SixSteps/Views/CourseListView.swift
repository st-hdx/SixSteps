import SwiftUI

/// おすすめのコースの一覧。**この画面は読むだけ**で、記録も現在地も動かさない。
/// 「何から始めればいいか」が分からない人の入口なので、やる量が軽い順に上から並べる。
struct CourseListView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(CourseKind.allCases) { course in
                        NavigationLink(value: course) {
                            CourseRow(course: course)
                        }
                    }
                } footer: {
                    Text("courses_footer")
                }
            }
            .navigationTitle("courses_title")
            .navigationDestination(for: CourseKind.self) { course in
                CourseDetailView(course: course)
            }
            // コースの中の種目から、その種目の画面へ入れるようにする。
            // 行き先は NavigationStack の根に書く(押した先の画面に書いても引き継がれない)。
            .navigationDestination(for: ExerciseKind.self) { kind in
                ExerciseDetailView(kind: kind)
            }
        }
    }
}

private struct CourseRow: View {
    @EnvironmentObject private var store: Store
    let course: CourseKind

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Image(systemName: course.symbol)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 24)
                Text(course.displayName)
                    .font(.headline)
                Spacer(minLength: 0)
                if store.isSelected(course) {
                    Label("course_selected_badge", systemImage: "checkmark.circle.fill")
                        .labelStyle(.iconOnly)
                        .foregroundStyle(Theme.accent)
                }
            }

            Text(course.audience)
                .font(.caption2.bold())
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Theme.accent.opacity(0.14), in: Capsule())
                .foregroundStyle(Theme.accent)

            Text(Formats.courseSummary(course))
                .font(.caption)
                .foregroundStyle(.secondary)

            WeekStrip(course: course)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .contain)
    }
}

/// 1週間の帯。やる日が塗られ、休みが抜ける。
/// 曜日と休みは下の画面に文字で出るので、読み上げからは外す。
private struct WeekStrip: View {
    let course: CourseKind

    var body: some View {
        HStack(spacing: 4) {
            ForEach(course.week()) { day in
                Text(day.initial)
                    .font(.caption2.bold())
                    .foregroundStyle(day.isRest ? Color.secondary : Color.white)
                    .frame(width: 22, height: 22)
                    .background(day.isRest ? Color.secondary.opacity(0.12) : Theme.accent,
                                in: Circle())
            }
        }
        .accessibilityHidden(true)
    }
}

/// 1つのコースの中身。1週間のどこで何をやるか、休みがいつかを曜日ごとに並べる。
struct CourseDetailView: View {
    @EnvironmentObject private var store: Store
    let course: CourseKind

    /// 計測は画面ごとに1回だけ。`onAppear` は戻ってくるたびに呼ばれるので、
    /// これが無いと同じ閲覧が何件も積まれる。
    @State private var tracked = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(course.audience)
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Theme.accent.opacity(0.14), in: Capsule())
                        .foregroundStyle(Theme.accent)
                    Text(Formats.courseSummary(course))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(course.rationale)
                        .font(.footnote)
                }
                .padding(.vertical, 4)
            }

            Section {
                if store.isSelected(course) {
                    Label("course_is_selected", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Theme.accent)
                    Button(role: .destructive) {
                        select(nil)
                    } label: {
                        Text("course_deselect")
                    }
                } else {
                    Button {
                        select(course)
                    } label: {
                        Label("course_select", systemImage: "checkmark.circle")
                    }
                }
            } footer: {
                Text("course_select_footer")
            }

            Section {
                ForEach(course.week()) { day in
                    if day.isRest {
                        RestRow(day: day)
                    } else {
                        ForEach(Array(day.kinds.enumerated()), id: \.offset) { index, kind in
                            NavigationLink(value: kind) {
                                PlanRow(day: day, order: index + 1,
                                        total: day.kinds.count, kind: kind)
                            }
                        }
                    }
                }
            } header: {
                Text("course_section_week")
            } footer: {
                Text("course_week_footer")
            }

            Section {
                HowRow(textKey: "course_how_steps", symbol: "arrow.up.forward")
                HowRow(textKey: "course_how_order", symbol: "list.number")
                HowRow(textKey: "course_how_weekday", symbol: "calendar")
            } header: {
                Text("course_section_how")
            }
        }
        .navigationTitle(course.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !tracked else { return }
            tracked = true
            Analytics.shared.track(AnalyticsEvent.courseViewed, ["course": course.analyticsID])
        }
    }

    /// 選ぶ/やめるをまとめて1箇所に。やめたぶんも "none" で送らないと、
    /// 選ばれた数だけが積み上がって「選んだまま続いている」ように読めてしまう。
    private func select(_ chosen: CourseKind?) {
        store.selectCourse(chosen)
        Analytics.shared.track(AnalyticsEvent.courseSelected,
                               ["course": chosen?.analyticsID ?? "none"])
    }
}

/// やる日の1行。曜日は**その日の最初の種目にだけ**出して、2種目目は字下げのまま続ける。
private struct PlanRow: View {
    @EnvironmentObject private var store: Store
    let day: CourseDay
    let order: Int
    let total: Int
    let kind: ExerciseKind

    var body: some View {
        let number = store.currentStep(for: kind)
        let step = store.step(kind, number)

        HStack(alignment: .top, spacing: 10) {
            Text(order == 1 ? day.shortName : "")
                .font(.subheadline.bold())
                .foregroundStyle(Theme.accent)
                .frame(width: 40, alignment: .leading)

            Image(systemName: kind.symbol)
                .foregroundStyle(Theme.accent)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(Formats.dayOrder(order, total: total, name: kind.displayName))
                    .font(.subheadline)
                // いま何段目かを並べておけば、コースの画面だけで今日やる内容が分かる
                Text(Formats.stepWithName(number, step))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .contain)
    }
}

/// 休みの日の1行。**空けずに「休み」と書く。**
/// 行ごと省くと、やる日だけが並んで「毎日やるのか」と読めてしまう。
private struct RestRow: View {
    let day: CourseDay

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(day.shortName)
                .font(.subheadline.bold())
                .foregroundStyle(.secondary)
                .frame(width: 40, alignment: .leading)
            Text("course_rest")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        // 曜日と「休み」は別の要素のまま置く。まとめると読み上げは自然になるが、
        // 休みの日数をUIテストから数えられなくなる。
        .accessibilityElement(children: .contain)
    }
}

private struct HowRow: View {
    let textKey: LocalizedStringKey
    let symbol: String

    var body: some View {
        Label {
            Text(textKey)
                .font(.footnote)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(Theme.accent)
        }
    }
}

extension Formats {
    /// 「週2日・休み5日　1日2種目」。値が入る文は必ず String(format:) を通す。
    static func courseSummary(_ course: CourseKind) -> String {
        let days = course.daysSummary
        let perDay = course.perDaySummary
        return String(format: NSLocalizedString("course_summary", comment: ""), days, perDay)
    }
}
