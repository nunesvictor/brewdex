import ActivityKit
import SwiftUI
import WidgetKit

/// TESTE da #205: uma Live Activity mínima, para ver se o BariStore assina
/// a extensão e o App Group com a conta gratuita. Mostra o tempo correndo e
/// o que o app gravou no App Group (ou "sem App Group").
@main
struct BrewTimerBundle: WidgetBundle {
  var body: some Widget {
    if #available(iOS 16.1, *) {
      BrewTimerLiveActivity()
    }
  }
}

@available(iOS 16.1, *)
struct BrewTimerLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: BrewTimerAttributes.self) { context in
      VStack(alignment: .leading, spacing: 4) {
        Text(context.attributes.method).font(.headline)
        Text(timerInterval: context.state.startedAt...Date.distantFuture, countsDown: false)
          .font(.system(size: 34, weight: .semibold).monospacedDigit())
        Text(context.state.next).font(.subheadline)
        Text(groupCheck()).font(.caption).foregroundStyle(.secondary)
      }
      .padding()
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) { Text("☕") }
        DynamicIslandExpandedRegion(.trailing) {
          Text(timerInterval: context.state.startedAt...Date.distantFuture, countsDown: false)
            .monospacedDigit()
        }
        DynamicIslandExpandedRegion(.bottom) {
          Text("\(context.attributes.method) · \(context.state.next)")
        }
      } compactLeading: {
        Text("☕")
      } compactTrailing: {
        Text(timerInterval: context.state.startedAt...Date.distantFuture, countsDown: false)
          .monospacedDigit()
          .frame(width: 44)
      } minimal: {
        Text("☕")
      }
    }
  }

  private func groupCheck() -> String {
    guard let shared = UserDefaults(suiteName: brewAppGroup),
          let stamp = shared.string(forKey: "teste")
    else { return "App Group: não" }
    return "App Group: ok (\(stamp))"
  }
}
