import ActivityKit
import SwiftUI
import WidgetKit

/// A Live Activity do cronômetro (#205): o método e o relógio, a barra até
/// o fim do período ideal e as etapas com a hora.
@main
struct BrewTimerBundle: WidgetBundle {
  var body: some Widget {
    if #available(iOS 16.1, *) {
      BrewTimerLiveActivity()
    }
  }
}

/// As cores do app (core/theme/app_palette.dart), no fundo escuro.
private let caramel = Color(red: 0.85, green: 0.69, blue: 0.48)
private let cream = Color(red: 0.96, green: 0.93, blue: 0.87)
private let roast = Color(red: 0.16, green: 0.12, blue: 0.09)

@available(iOS 16.1, *)
struct BrewTimerLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: BrewTimerAttributes.self) { context in
      LockScreenView(attributes: context.attributes, state: context.state)
        .activityBackgroundTint(roast.opacity(0.85))
        .activitySystemActionForegroundColor(cream)
    } dynamicIsland: { context in
      let a = context.attributes
      return DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Text("☕ \(a.method.uppercased())")
            .font(.caption.weight(.bold))
            .foregroundStyle(caramel)
            .lineLimit(1)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Clock(startedAt: a.startedAt)
            .font(.title2.weight(.semibold))
            .foregroundStyle(caramel)
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(alignment: .leading, spacing: 6) {
            WindowBar(attributes: a)
            Text(nextLine(a, context.state))
              .font(.footnote)
              .lineLimit(1)
          }
        }
      } compactLeading: {
        Text("☕")
      } compactTrailing: {
        Clock(startedAt: a.startedAt)
          .foregroundStyle(caramel)
          .frame(width: 48)
      } minimal: {
        Text("☕")
      }
    }
  }

  /// A próxima etapa com a hora; na última, o período ideal.
  private func nextLine(
    _ a: BrewTimerAttributes, _ state: BrewTimerAttributes.ContentState
  ) -> String {
    let next = state.current + 1
    guard next < a.steps.count else { return a.window }
    return "\(brewMinSec(a.steps[next].at)) · \(a.steps[next].title)"
  }
}

/// O relógio contando desde o "Começar", desenhado pelo iOS.
@available(iOS 16.1, *)
private struct Clock: View {
  let startedAt: Date

  var body: some View {
    Text(timerInterval: startedAt...Date.distantFuture, countsDown: false)
      .monospacedDigit()
      .multilineTextAlignment(.trailing)
  }
}

/// A barra até o fim do período ideal, com ele marcado. Anda sozinha.
@available(iOS 16.1, *)
private struct WindowBar: View {
  let attributes: BrewTimerAttributes

  var body: some View {
    let a = attributes
    let end = a.startedAt.addingTimeInterval(TimeInterval(a.windowMax))
    ProgressView(timerInterval: a.startedAt...end, countsDown: false) {
      EmptyView()
    } currentValueLabel: {
      EmptyView()
    }
    .tint(caramel)
    .overlay {
      GeometryReader { geo in
        let start = CGFloat(a.windowMin) / CGFloat(max(a.windowMax, 1))
        RoundedRectangle(cornerRadius: 3)
          .stroke(cream, lineWidth: 1.5)
          .frame(width: geo.size.width * (1 - start), height: 12)
          .offset(x: geo.size.width * start, y: geo.size.height / 2 - 6)
      }
    }
  }
}

@available(iOS 16.1, *)
private struct LockScreenView: View {
  let attributes: BrewTimerAttributes
  let state: BrewTimerAttributes.ContentState

  var body: some View {
    let a = attributes
    VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .firstTextBaseline) {
        Text("☕ \(a.method.uppercased())")
          .font(.subheadline.weight(.bold))
          .foregroundStyle(caramel)
          .lineLimit(1)
        Spacer()
        Clock(startedAt: a.startedAt)
          .font(.system(size: 32, weight: .semibold))
          .foregroundStyle(cream)
      }
      VStack(alignment: .trailing, spacing: 2) {
        WindowBar(attributes: a)
        Text(a.window).font(.caption2).foregroundStyle(cream.opacity(0.7))
      }
      VStack(alignment: .leading, spacing: 3) {
        ForEach(Array(a.steps.enumerated()), id: \.offset) { index, step in
          HStack(spacing: 8) {
            Text(brewMinSec(step.at))
              .monospacedDigit()
              .frame(width: 36, alignment: .leading)
              .opacity(0.75)
            Text(step.title).lineLimit(1)
          }
          .font(.footnote.weight(index == state.current ? .semibold : .regular))
          .foregroundStyle(index == state.current ? caramel : cream)
          .opacity(index < state.current ? 0.45 : 1)
        }
      }
    }
    .padding(16)
  }
}
