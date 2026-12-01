import SwiftUI

struct JobDescriptionCard: View {
    let job: JobPosting
    /// `nil` when no match result exists (profile gate or matching unavailable); plain text then.
    let highlightSegments: [JDHighlightSegment]?

    var body: some View {
        DetailCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("岗位描述")
                    .font(.headline)

                if job.descriptionPlainText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("暂无 JD 正文")
                        .foregroundStyle(.secondary)
                } else if let highlightSegments {
                    JDHighlightedText(segments: highlightSegments)
                } else {
                    Text(job.descriptionPlainText)
                        .font(.body)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

