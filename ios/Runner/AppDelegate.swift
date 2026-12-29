import ActivityKit
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // TESTE da #205: a Live Activity só pode começar com o app na frente.
    NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
    ) { [weak self] _ in self?.startTestActivity() }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  /// TESTE da #205: grava no App Group e abre uma Live Activity quando o app
  /// fica ativo, para conferir a assinatura pelo
  /// BariStore. Sai antes do merge.
  private var testStarted = false

  func startTestActivity() {
    guard !testStarted else { return }
    testStarted = true
    UserDefaults(suiteName: brewAppGroup)?.set(
      DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .short),
      forKey: "teste")
    guard #available(iOS 16.2, *) else { return }
    guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
    for activity in Activity<BrewTimerAttributes>.activities {
      Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }
    let state = BrewTimerAttributes.ContentState(
      startedAt: Date(), next: "4:00 · desça o êmbolo")
    _ = try? Activity.request(
      attributes: BrewTimerAttributes(method: "Prensa francesa (teste)"),
      content: .init(state: state, staleDate: nil))
  }
}
