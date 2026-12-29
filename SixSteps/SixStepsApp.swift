import SwiftUI

@main
struct SixStepsApp: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .tint(Theme.accent)
                .onAppear {
                    Analytics.shared.track(AnalyticsEvent.appOpen)
                    // 1件しか積まれていないと背面に回すまで送られない。
                    // 起動直後に出しておけば、前回の持ち越しぶんも一緒に片付く。
                    Analytics.shared.flush()
                }
        }
    }
}
