import SwiftUI

@main
struct MealMateApp: App {
    @StateObject private var store = MealMateStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}
