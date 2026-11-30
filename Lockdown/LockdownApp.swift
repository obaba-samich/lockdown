import SwiftUI

@main
struct LockdownApp: App {
    @StateObject private var model = LockModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
        }
    }
}
