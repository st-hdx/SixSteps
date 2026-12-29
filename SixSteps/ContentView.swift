import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            ExerciseListView()
                .tabItem { Label("種目", systemImage: "list.bullet") }

            HistoryView()
                .tabItem { Label("履歴", systemImage: "clock.arrow.circlepath") }
        }
    }
}
