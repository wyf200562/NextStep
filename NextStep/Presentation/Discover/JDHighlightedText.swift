import SwiftUI

/// Renders plain JD text with matched skills green and missing skills red.
struct JDHighlightedText: View {
    let segments: [JDHighlightSegment]

    private var attributedText: AttributedString {
        var result = AttributedString()
        for segment in segments {
            var piece = AttributedString(segment.text)
            switch segment.kind {
            case .matched:
                piece.foregroundColor = .green
                piece.backgroundColor = Color.green.opacity(0.13)
            case .missing:
                piece.foregroundColor = .red
                piece.backgroundColor = Color.red.opacity(0.11)
            case nil:
                break
            }
            result.append(piece)
        }
        return result
    }

    var body: some View {
        Text(attributedText)
            .font(.body)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
    }
}
