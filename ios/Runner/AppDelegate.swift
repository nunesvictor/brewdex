import ActivityKit
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Um app que abre do zero não tem cronômetro: uma Live Activity que
    // sobrou (o app foi encerrado no meio do preparo) sai (#205).
    BrewTimerChannel.endAll()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "BrewTimerChannel") {
      BrewTimerChannel.register(messenger: registrar.messenger())
    }
  }
}

/// O canal com o Dart para a Live Activity do cronômetro (#205):
/// `start`, `update` e `end`, chamados por lib/core/platform/native.dart.
/// Abaixo do iOS 16.2, ou com as atividades desligadas, não faz nada.
enum BrewTimerChannel {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "brewdex/live_activity", binaryMessenger: messenger)
    // Os botões da atividade (#223): o toque vai para o cronômetro do Dart,
    // que responde se atendeu.
    BrewTimerActions.handler = { action, at in
      await withCheckedContinuation { done in
        // O canal do Flutter só fala pela thread principal.
        DispatchQueue.main.async {
          channel.invokeMethod(
            "action",
            arguments: ["action": action, "at": Int(at.timeIntervalSince1970 * 1000)]
          ) { reply in done.resume(returning: reply as? Bool ?? false) }
        }
      }
    }
    BrewTimerActions.onUnhandled = { endAll() }
    channel.setMethodCallHandler { call, result in
      guard #available(iOS 16.2, *) else { return result(nil) }
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "start": start(args)
      case "update": update(current: args["current"] as? Int ?? 0)
      case "restart": restart(startedAt: date(args["startedAt"]))
      case "end": endAll()
      default: return result(FlutterMethodNotImplemented)
      }
      result(nil)
    }
  }

  @available(iOS 16.2, *)
  private static func start(_ args: [String: Any]) {
    endAll()
    guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
    let steps = (args["steps"] as? [[String: Any]] ?? []).map {
      BrewTimerAttributes.Step(at: $0["at"] as? Int ?? 0, title: $0["title"] as? String ?? "")
    }
    let attributes = BrewTimerAttributes(
      method: args["method"] as? String ?? "",
      window: args["window"] as? String ?? "",
      windowMin: args["windowMin"] as? Int ?? 0,
      windowMax: args["windowMax"] as? Int ?? 0,
      steps: steps,
      stepOf: args["stepOf"] as? [String] ?? [],
      stepAt: args["stepAt"] as? [String] ?? [],
      restart: args["restart"] as? String ?? "",
      stop: args["stop"] as? String ?? "")
    let state = BrewTimerAttributes.ContentState(
      current: args["current"] as? Int ?? 0, startedAt: date(args["startedAt"]))
    _ = try? Activity.request(
      attributes: attributes, content: .init(state: state, staleDate: nil))
  }

  /// Milissegundos desde 1970, como o Dart manda.
  private static func date(_ millis: Any?) -> Date {
    Date(timeIntervalSince1970: TimeInterval(millis as? Int ?? 0) / 1000)
  }

  @available(iOS 16.2, *)
  private static func update(current: Int) {
    for activity in Activity<BrewTimerAttributes>.activities {
      var state = activity.content.state
      state.current = current
      Task { await activity.update(.init(state: state, staleDate: nil)) }
    }
  }

  /// O "Recomeçar" (#223): a mesma atividade, contando de novo. Atualizar
  /// vale com o app no fundo; abrir uma nova, não.
  @available(iOS 16.2, *)
  private static func restart(startedAt: Date) {
    let state = BrewTimerAttributes.ContentState(current: 0, startedAt: startedAt)
    for activity in Activity<BrewTimerAttributes>.activities {
      Task { await activity.update(.init(state: state, staleDate: nil)) }
    }
  }

  static func endAll() {
    guard #available(iOS 16.2, *) else { return }
    for activity in Activity<BrewTimerAttributes>.activities {
      Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }
  }
}
