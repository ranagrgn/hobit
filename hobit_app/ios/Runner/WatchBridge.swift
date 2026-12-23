import Flutter
import WatchConnectivity

/// iPhone side of the hobit Apple Watch bridge.
///
/// Flutter -> watch: "updateHabits" on channel "hobit/watch" becomes the
///                   WCSession application context (the watch always shows
///                   the latest list, even if it was not running).
/// watch -> Flutter: messages / queued user info { id, done } become
///                   "setDone" calls on the same channel.
///
/// Register it in AppDelegate.swift right next to
/// `GeneratedPluginRegistrant.register(with: ...)`:
///
///     WatchBridge.register(with: <the same argument>)
final class WatchBridge: NSObject, WCSessionDelegate {
  static let shared = WatchBridge()

  private var channel: FlutterMethodChannel?
  private var pendingContext: [String: Any]?

  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "HobitWatchBridge") else { return }
    let channel = FlutterMethodChannel(name: "hobit/watch", binaryMessenger: registrar.messenger())
    shared.channel = channel
    channel.setMethodCallHandler { call, result in
      if call.method == "updateHabits", let args = call.arguments as? [String: Any] {
        shared.send(context: args)
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    shared.activate()
  }

  private func activate() {
    guard WCSession.isSupported() else { return }
    let session = WCSession.default
    session.delegate = self
    session.activate()
  }

  private func send(context: [String: Any]) {
    guard WCSession.isSupported() else { return }
    let session = WCSession.default
    guard session.activationState == .activated else {
      pendingContext = context
      return
    }
    guard session.isPaired, session.isWatchAppInstalled else { return }
    do {
      try session.updateApplicationContext(context)
    } catch {
      print("hobit watch: could not update context: \(error)")
    }
  }

  private func forward(_ payload: [String: Any]) {
    guard let id = payload["id"] as? String, let done = payload["done"] as? Bool else { return }
    DispatchQueue.main.async {
      self.channel?.invokeMethod("setDone", arguments: ["id": id, "done": done])
    }
  }

  // MARK: - WCSessionDelegate

  func session(_ session: WCSession,
               activationDidCompleteWith activationState: WCSessionActivationState,
               error: Error?) {
    if activationState == .activated, let pending = pendingContext {
      pendingContext = nil
      DispatchQueue.main.async { self.send(context: pending) }
    }
  }

  func sessionDidBecomeInactive(_ session: WCSession) {}

  func sessionDidDeactivate(_ session: WCSession) {
    WCSession.default.activate()
  }

  func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
    forward(message)
  }

  func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
    forward(userInfo)
  }
}
