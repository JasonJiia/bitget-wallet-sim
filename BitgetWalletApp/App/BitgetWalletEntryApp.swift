import SwiftUI

@main
struct BitgetWalletEntryApp: App {
    @StateObject private var store = WalletStore()

    var body: some Scene {
        WindowGroup {
            WalletRootView()
                .environmentObject(store)
                .preferredColorScheme(.light)
        }
    }
}
