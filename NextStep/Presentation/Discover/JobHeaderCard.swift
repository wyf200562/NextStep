import UIKit
import SwiftUI

struct JobHeaderCard: View {
    let job: JobPosting

    var body: some View {
        DetailCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(job.companyName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(job.title)
                            .font(.title2.bold())
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    SourceBadge(method: job.intakeMethod)
                }

                VStack(alignment: .leading, spacing: 7) {
                    if let location = job.location, !location.isEmpty {
                        fact(location, systemImage: "mappin.and.ellipse")
                    }
                    if let jobType = JobTypeOption.displayName(forJobType: job.jobType) {
                        fact(jobType, systemImage: "briefcase")
                    }
                    if let publishedAt = job.publishedAt {
                        fact(
                            "发布于 \(ApplicationDateFormatting.monthDay(publishedAt))",
                            systemImage: "calendar"
                        )
                    }
                    if let salary = job.salary, !salary.isEmpty {
                        fact(salary, systemImage: "banknote")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if !job.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(job.tags, id: \.self) { tag in
                                Text(tag)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Color(uiColor: .tertiarySystemFill)))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
    }

    private func fact(_ text: String, systemImage: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: systemImage)
                .foregroundStyle(Color.accentColor)
        }
    }
}
