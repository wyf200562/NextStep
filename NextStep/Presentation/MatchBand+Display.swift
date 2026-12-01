import SwiftUI

/// `MatchBand` is a `Domain` type; this is only how the presentation layer tints it. Two screens read
/// the tint (Discover's hero, Applications' compact summary), which is why it sits at the layer root.
extension MatchBand {
    var tint: Color {
        switch self {
        case .strong: .green
        case .medium: .orange
        case .low: .red
        }
    }
}
