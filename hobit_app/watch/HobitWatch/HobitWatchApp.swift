import SwiftUI

@main
struct HobitWatchApp: App {
  @StateObject private var session = WatchSessionManager()

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environmentObject(session)
    }
  }
}
