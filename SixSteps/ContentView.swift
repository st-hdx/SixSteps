import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            ExerciseListView()
                .tabItem { Label("tab_exercises", systemImage: "list.bullet") }

            HistoryView()
                .tabItem { Label("tab_history", systemImage: "clock.arrow.circlepath") }
        }
    }
}
