import Foundation
import Testing
@testable import NextStep

@Suite("WebURL")
struct WebURLTests {
    @Test(arguments: [
        "https://example.com/jobs/1",
        "http://example.com",
        "HTTPS://Example.com/jobs/1",
        "  https://example.com/jobs/1  ",
        "example.com/jobs/1",
        "  www.example.com  ",
    ])
    func acceptsAbsoluteHTTPURLsWithAHost(raw: String) {
        #expect(WebURL.parse(raw) != nil)
    }

    @Test func schemeLessInputIsCompletedToHTTPS() throws {
        let url = try #require(WebURL.parse("example.com/jobs/1"))

        #expect(url == URL(string: "https://example.com/jobs/1"))
    }

    @Test(arguments: [
        "ftp://example.com/job",
        "not-a-url",
        "https://",
        "mailto:jobs@example.com",
        "localhost:3000",
        "   ",
        "",
    ])
    func rejectsNonWebAndBlankInputs(raw: String) {
        #expect(WebURL.parse(raw) == nil)
    }

    @Test func nilInputIsRejected() {
        #expect(WebURL.parse(nil) == nil)
    }

    @Test func validatesAlreadyParsedURLs() throws {
        let secure = try #require(URL(string: "https://example.com/jobs/1"))
        let plain = try #require(URL(string: "http://example.com"))
        let insecureScheme = try #require(URL(string: "ftp://example.com/job"))

        #expect(WebURL.isValid(secure))
        #expect(WebURL.isValid(plain))
        #expect(WebURL.isValid(insecureScheme) == false)
        #expect(URL(string: "https://").map(WebURL.isValid) == false)
    }
}
