import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            ExerciseListView()
                .tabItem { Label("tab_exercises", systemImage: "list.bullet") }

            CourseListView()
                .tabItem { Label("tab_courses", systemImage: "calendar") }

            HistoryView()
                .tabItem { Label("tab_history", systemImage: "clock.arrow.circlepath") }
        }
    }
}
