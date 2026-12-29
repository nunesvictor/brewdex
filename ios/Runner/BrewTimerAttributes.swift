import ActivityKit
import Foundation

/// O preparo em andamento como Live Activity (#205). Este arquivo entra no
/// app e na extensão BrewTimer: os dois precisam do mesmo tipo.
@available(iOS 16.1, *)
struct BrewTimerAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    /// A hora do "Começar": o tempo conta sozinho a partir dela.
    var startedAt: Date
    /// O próximo aviso, já escrito.
    var next: String
  }

  /// O método, já escrito ("Prensa francesa").
  var method: String
}

/// O App Group compartilhado entre o app e a extensão.
let brewAppGroup = "group.dev.nunesvictor.brewdex"
