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
          Clock(startedAt: context.state.startedAt)
            .font(.title2.weight(.semibold))
            .foregroundStyle(caramel)
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(alignment: .leading, spacing: 6) {
            StepsBar(attributes: a, startedAt: context.state.startedAt)
            Text(nextLine(a, context.state))
              .font(.footnote)
              .lineLimit(1)
            ActionButtons(attributes: a)
          }
        }
      } compactLeading: {
        Text("☕")
      } compactTrailing: {
        Clock(startedAt: context.state.startedAt)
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

/// A barra por etapa (#216): uma barrinha por etapa, lado a lado, cada uma
/// enchendo no seu tempo (anda sozinha, desenhada pelo iOS). A largura
/// segue a raiz quadrada da duração: a etapa longa fica maior, e a curta não
/// some. A última vai até o fim do período ideal e leva a moldura.
@available(iOS 16.1, *)
private struct StepsBar: View {
  let attributes: BrewTimerAttributes
  let startedAt: Date

  /// O começo e o fim de cada etapa, em segundos desde o "Começar".
  private var spans: [(start: Int, end: Int)] {
    let a = attributes
    return a.steps.indices.map { i in
      let end = i + 1 < a.steps.count ? a.steps[i + 1].at : a.windowMax
      return (a.steps[i].at, max(end, a.steps[i].at + 1))
    }
  }

  var body: some View {
    let a = attributes
    let parts = spans
    let weights = parts.map { sqrt(Double($0.end - $0.start)) }
    let total = max(weights.reduce(0, +), 1)
    let gap: CGFloat = 4
    GeometryReader { geo in
      let room = geo.size.width - gap * CGFloat(max(parts.count - 1, 0))
      HStack(spacing: gap) {
        ForEach(Array(parts.enumerated()), id: \.offset) { index, span in
          let from = startedAt.addingTimeInterval(TimeInterval(span.start))
          let to = startedAt.addingTimeInterval(TimeInterval(span.end))
          ProgressView(timerInterval: from...to, countsDown: false) {
            EmptyView()
          } currentValueLabel: {
            EmptyView()
          }
          .tint(caramel)
          .padding(.horizontal, index == parts.count - 1 ? 2 : 0)
          .overlay {
            if index == parts.count - 1 {
              RoundedRectangle(cornerRadius: 4).stroke(cream, lineWidth: 1.5)
                .frame(height: 12)
            }
          }
          .frame(width: room * CGFloat(weights[index] / total))
        }
      }
      .frame(height: geo.size.height)
    }
    .frame(height: 14)
  }
}

/// "Recomeçar" e "Parar" (#223), como na tela do cronômetro. Só no iOS 17+,
/// onde o botão da atividade pode chamar o app sem abri-lo.
@available(iOS 16.1, *)
private struct ActionButtons: View {
  let attributes: BrewTimerAttributes

  var body: some View {
    if #available(iOS 17.0, *) {
      HStack(spacing: 8) {
        Button(intent: BrewTimerIntent(action: "restart")) {
          Label(attributes.restart, systemImage: "arrow.counterclockwise")
            .frame(maxWidth: .infinity)
        }
        .tint(cream.opacity(0.18))
        .foregroundStyle(cream)
        Button(intent: BrewTimerIntent(action: "stop")) {
          Label(attributes.stop, systemImage: "stop.fill")
            .frame(maxWidth: .infinity)
        }
        .tint(caramel)
        .foregroundStyle(roast)
      }
      .buttonStyle(.borderedProminent)
      .buttonBorderShape(.capsule)
      .font(.footnote.weight(.semibold))
      .lineLimit(1)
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
          .minimumScaleFactor(0.8)
          .layoutPriority(1)
        Spacer(minLength: 8)
        Clock(startedAt: state.startedAt)
          .font(.system(size: 26, weight: .semibold))
          .foregroundStyle(cream)
      }
      VStack(spacing: 3) {
        StepsBar(attributes: a, startedAt: state.startedAt)
        HStack {
          if a.stepOf.indices.contains(state.current) {
            Text(a.stepOf[state.current])
          }
          Spacer()
          Text(a.window)
        }
        .font(.caption2)
        .foregroundStyle(cream.opacity(0.7))
      }
      VStack(alignment: .leading, spacing: 3) {
        ForEach(Array(a.steps.enumerated()), id: \.offset) { index, step in
          HStack(spacing: 8) {
            Text(brewMinSec(step.at))
              .monospacedDigit()
              .frame(width: 36, alignment: .leading)
              .opacity(0.75)
            Text("\(index + 1)")
              .font(.caption2)
              .frame(width: 16, height: 16)
              .overlay(Circle().stroke(lineWidth: 1).opacity(0.8))
            Text(step.title).lineLimit(1)
          }
          .font(.footnote.weight(index == state.current ? .semibold : .regular))
          .foregroundStyle(index == state.current ? caramel : cream)
          .opacity(index < state.current ? 0.45 : 1)
        }
      }
      ActionButtons(attributes: a)
    }
    .padding(16)
  }
}
