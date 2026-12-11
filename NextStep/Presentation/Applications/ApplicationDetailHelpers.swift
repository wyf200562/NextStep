import Foundation

struct ApplicationJobPostingSummary: Equatable {
    let title: String
    let companyName: String
    let sourceName: String
    let jobURL: URL?

    init?(jobPosting: JobPosting?) {
        guard let jobPosting else { return nil }
        self.title = jobPosting.title
        self.companyName = jobPosting.companyName
        self.sourceName = jobPosting.intakeMethod.displayName
        self.jobURL = jobPosting.jobURL
    }
}
