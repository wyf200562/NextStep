import os
import SwiftUI

/// One interview round as a row, plus the colour its result wears.
///
/// A member of the screen: past rounds grey out against the view model's clock.
extension ApplicationDetailView {
    func roundRow(_ round: InterviewRound) -> some View {
        let isPast = round.scheduledAt < viewModel.currentDate
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(ApplicationNodeCopy.title(forRound: round))
                    .font(.subheadline.weight(.semibold))
                Spacer(minLength: 8)
                Text(round.result.displayName)
                    .font(.caption)
                    .foregroundStyle(roundResultColor(round.result))
            }
            Text("\(round.format.displayName) · \(ApplicationDateFormatting.monthDayTime(round.scheduledAt))")
                .font(.caption)
                .foregroundStyle(.secondary)
            if let contact = round.contact, !contact.isEmpty {
                Text("联系人：\(contact)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(isPast ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("编辑这轮面试")
    }

    func roundResultColor(_ result: InterviewResult) -> Color {
        switch result {
        case .pending: .secondary
        case .passed: .green
        case .failed: .red
        case .cancelled: .secondary
        }
    }
}
