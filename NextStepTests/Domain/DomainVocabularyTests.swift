import Foundation
import Testing
@testable import NextStep

@Suite("Domain vocabulary")
struct DomainVocabularyTests {
    @Test func applicationStatusUsesStableRawValuesAndChineseDisplayNames() {
        #expect(ApplicationStatus.allCases.map(\.rawValue) == [
            "wishlist", "applied", "oa", "interview", "offer", "rejected", "withdrawn",
        ])
        #expect(ApplicationStatus.allCases.map(\.displayName) == [
            "想投", "已投", "OA/笔试", "面试", "Offer", "已拒", "已撤",
        ])
        #expect(ApplicationStatus(rawValue: "oa") == .oa)
        #expect(ApplicationStatus(rawValue: "unknown") == nil)
    }

    @Test func jobIntakeMethodUsesStableRawValues() {
        #expect(JobIntakeMethod.allCases.map(\.rawValue) == ["remotive", "manual", "url"])
        #expect(JobIntakeMethod.remotive.displayName == "Remotive")
        #expect(JobIntakeMethod.manual.displayName == "手动导入")
        #expect(JobIntakeMethod.url.displayName == "链接导入")
    }

    @Test func jobTypeUsesStableRawValuesAndChineseDisplayNames() {
        #expect(JobType.allCases.map(\.rawValue) == [
            "internship", "full_time", "contract", "freelance", "part_time",
        ])
        #expect(JobType.allCases.map(\.displayName) == [
            "实习", "全职", "合同", "自由职业", "兼职",
        ])
    }

    @Test func jobTypeParsingAcceptsCurrentAndLegacySpellings() {
        #expect(JobType.parsing("internship") == .internship)
        #expect(JobType.parsing("Intern") == .internship)
        #expect(JobType.parsing(" 实习 ") == .internship)

        #expect(JobType.parsing("full_time") == .fullTime)
        #expect(JobType.parsing("full-time") == .fullTime)
        #expect(JobType.parsing("fulltime") == .fullTime)
        #expect(JobType.parsing("permanent") == .fullTime)
        #expect(JobType.parsing("全职") == .fullTime)

        #expect(JobType.parsing("contractor") == .contract)
        #expect(JobType.parsing("合同") == .contract)
        #expect(JobType.parsing("freelancer") == .freelance)
        #expect(JobType.parsing("自由职业") == .freelance)

        #expect(JobType.parsing("part_time") == .partTime)
        #expect(JobType.parsing("part-time") == .partTime)
        #expect(JobType.parsing("parttime") == .partTime)
        #expect(JobType.parsing("兼职") == .partTime)

        #expect(JobType.parsing("other") == nil)
        #expect(JobType.parsing("") == nil)
        #expect(JobType.parsing(nil) == nil)
    }

    @Test func jobTypeParsingFoldsWidthCaseAndDashVariants() {
        #expect(JobType.parsing("FULL-TIME") == .fullTime)
        #expect(JobType.parsing("  Full   Time  ") == .fullTime)
        #expect(JobType.parsing("full–time") == .fullTime)
        #expect(JobType.parsing("full—time") == .fullTime)
        #expect(JobType.parsing("ＦＵＬＬ＿ＴＩＭＥ") == .fullTime)
        #expect(JobType.parsing("part－time") == .partTime)
        #expect(JobType.parsing("intern\t ship") == nil)
    }

    @Test func interviewFormatAndResultUseStableRawValuesAndChineseDisplayNames() {
        #expect(InterviewFormat.allCases.map(\.rawValue) == ["phone", "video", "onsite", "other"])
        #expect(InterviewFormat.allCases.map(\.displayName) == ["电话", "视频", "现场", "其他"])

        #expect(InterviewResult.allCases.map(\.rawValue) == ["pending", "passed", "failed", "cancelled"])
        #expect(InterviewResult.allCases.map(\.displayName) == ["待定", "通过", "未通过", "取消"])
    }

    @Test func identityKeyFormatIsStableForRemotiveAndManualSources() {
        #expect(JobIdentityKey.remotive(externalID: "12345") == "remotive:12345")

        let id = UUID(uuidString: "9F1B2C3D-4E5F-6789-ABCD-EF0123456789")!
        #expect(JobIdentityKey.manual(id: id) == "manual:9f1b2c3d-4e5f-6789-abcd-ef0123456789")
    }
}
