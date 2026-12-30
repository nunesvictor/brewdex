import ActivityKit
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
  }

  /// "Prensa francesa".
  var method: String
  /// "período ideal 4:00–5:00".
  var window: String
  var startedAt: Date
  /// O período ideal, em segundos desde o "Começar".
  var windowMin: Int
  var windowMax: Int
  var steps: [Step]
  /// "etapa 1 de 4", … : um texto por etapa, já traduzido (#216).
  var stepOf: [String]
}

/// "4:05": minutos e segundos, como no app.
func brewMinSec(_ seconds: Int) -> String {
  String(format: "%d:%02d", seconds / 60, seconds % 60)
}
