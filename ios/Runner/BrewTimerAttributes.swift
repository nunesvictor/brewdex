import ActivityKit
import AppIntents
import Foundation

/// O preparo em andamento como Live Activity (#205). Entra nos dois alvos:
/// o app abre e atualiza a atividade; a extensão BrewTimer a desenha.
///
/// Os textos vêm prontos do app (Dart), nas duas línguas. Sem servidor de
/// push, o app só muda o conteúdo enquanto está aberto: o relógio e a barra
/// andam sozinhos, desenhados pelo iOS a partir de `startedAt`.
@available(iOS 16.1, *)
struct BrewTimerAttributes: ActivityAttributes {
  struct Step: Codable, Hashable {
    /// Segundos desde o "Começar".
    var at: Int
    var title: String
  }

  struct ContentState: Codable, Hashable {
    /// A etapa da vez, pelo que o app viu por último.
    var current: Int
    /// A hora do "Começar". Fica no estado, e não nos atributos, para o
    /// "Recomeçar" da própria atividade zerar a contagem (#223).
    var startedAt: Date
  }

  /// "Prensa francesa".
  var method: String
  /// "período ideal 4:00–5:00".
  var window: String
  /// O período ideal, em segundos desde o "Começar".
  var windowMin: Int
  var windowMax: Int
  var steps: [Step]
  /// "etapa 1 de 4", … : um texto por etapa, já traduzido (#216).
  var stepOf: [String]
  /// "aos 0:30", … : a hora de cada etapa, já traduzida (#229).
  var stepAt: [String]
  /// "Recomeçar" e "Parar", os botões da atividade (#223).
  var restart: String
  var stop: String
}

/// Os botões da Live Activity (#223, iOS 17+). Um `LiveActivityIntent` roda
/// no processo do app, acordado no fundo se preciso: o toque não abre o app.
/// Quem age é o cronômetro do Dart, pelo [BrewTimerActions.handler]; o
/// intent espera a resposta para o iOS não congelar o app no meio.
@available(iOS 17.0, *)
struct BrewTimerIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "BrewDex"
  static let isDiscoverable = false

  /// "stop" ou "restart".
  @Parameter(title: "Action")
  var action: String

  init() {}

  init(action: String) {
    self.action = action
  }

  func perform() async throws -> some IntentResult {
    await BrewTimerActions.run(action, at: Date())
    return .result()
  }
}

/// A ponte entre os botões e o app: o AppDelegate liga o [handler] ao
/// canal do Dart. Na extensão, nunca é chamado.
enum BrewTimerActions {
  /// Devolve se o cronômetro do app atendeu.
  static var handler: ((String, Date) async -> Bool)?

  static func run(_ action: String, at: Date) async {
    let handled = await handler?(action, at) ?? false
    // Sem o cronômetro (o app foi fechado e abriu agora no fundo), a
    // atividade não tem mais quem a mova: fecha.
    if !handled { onUnhandled?() }
  }

  /// O que fazer quando ninguém atende: no app, fechar as atividades.
  static var onUnhandled: (() -> Void)?
}

/// "4:05": minutos e segundos, como no app.
func brewMinSec(_ seconds: Int) -> String {
  String(format: "%d:%02d", seconds / 60, seconds % 60)
}
