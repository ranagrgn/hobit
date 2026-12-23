import Foundation
import WatchConnectivity

struct WatchHabit: Identifiable, Equatable {
  let id: String
  let title: String
  var done: Bool
  let priority: Int
}

/// Watch side of the bridge: receives today's habits from the iPhone and
/// sends check-ins back (immediately if the phone is reachable, otherwise
/// queued with transferUserInfo and delivered later).
final class WatchSessionManager: NSObject, ObservableObject, WCSessionDelegate {
  @Published var habits: [WatchHabit] = []
  @Published var hasData = false
  @Published var signedIn = true

  override init() {
    super.init()
    if WCSession.isSupported() {
      WCSession.default.delegate = self
      WCSession.default.activate()
    }
  }

  var doneCount: Int { habits.filter { $0.done }.count }

  func toggle(_ habit: WatchHabit) {
    guard let index = habits.firstIndex(where: { $0.id == habit.id }) else { return }
    habits[index].done.toggle()
    let payload: [String: Any] = ["id": habit.id, "done": habits[index].done]
    let session = WCSession.default
    if session.isReachable {
      session.sendMessage(payload, replyHandler: nil) { _ in
        session.transferUserInfo(payload)
      }
    } else {
      session.transferUserInfo(payload)
    }
  }

  private func apply(_ context: [String: Any]) {
    let list = context["habits"] as? [[String: Any]] ?? []
    let parsed: [WatchHabit] = list.compactMap { item in
      guard let id = item["id"] as? String, let title = item["title"] as? String else { return nil }
      return WatchHabit(
        id: id,
        title: title,
        done: item["done"] as? Bool ?? false,
        priority: item["priority"] as? Int ?? 1
      )
    }
    let signedIn = context["signedIn"] as? Bool ?? true
    DispatchQueue.main.async {
      self.habits = parsed
      self.signedIn = signedIn
      self.hasData = true
    }
  }

  // MARK: - WCSessionDelegate

  func session(_ session: WCSession,
               activationDidCompleteWith activationState: WCSessionActivationState,
               error: Error?) {
    if !session.receivedApplicationContext.isEmpty {
      apply(session.receivedApplicationContext)
    }
  }

  func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
    apply(applicationContext)
  }
}
