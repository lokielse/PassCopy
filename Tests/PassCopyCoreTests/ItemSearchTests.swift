import Foundation
import Testing
@testable import PassCopyCore

private func item(_ title: String, username: String = "", website: String = "", used: TimeInterval? = nil) -> Item {
    Item(title: title, password: "x", username: username, website: website,
         lastUsedAt: used.map { Date(timeIntervalSince1970: $0) })
}

@Suite struct ItemSearchTests {
    @Test func emptyQueryRecentFirstThenAlphabetical() {
        let items = [item("zeta"), item("Alpha"), item("old", used: 10), item("new", used: 20), item("beta")]
        #expect(ItemSearch.results(for: "", in: items).map(\.title) == ["new", "old", "Alpha", "beta", "zeta"])
    }

    @Test func prefixBeatsContains() {
        let items = [item("Digit Portal"), item("GitLab")]
        #expect(ItemSearch.results(for: "git", in: items).map(\.title) == ["GitLab", "Digit Portal"])
    }

    @Test func wordPrefix() {
        let items = [item("Reproduce"), item("Grafana prod")]
        #expect(ItemSearch.results(for: "prod", in: items).map(\.title) == ["Grafana prod", "Reproduce"])
    }

    @Test func fuzzySubsequence() {
        #expect(ItemSearch.results(for: "gtlb", in: [item("GitLab"), item("Jenkins")]).map(\.title) == ["GitLab"])
    }

    @Test func usernameAndWebsiteMatchRankLowest() {
        let items = [item("Mail", username: "jenkins-bot"), item("Jenkins"), item("CI", website: "jenkins.corp")]
        #expect(ItemSearch.results(for: "jenkins", in: items).map(\.title) == ["Jenkins", "CI", "Mail"])
    }

    @Test func caseAndDiacriticInsensitive() {
        #expect(ItemSearch.results(for: "CAFE", in: [item("Café")]).map(\.title) == ["Café"])
    }

    @Test func chineseTitle() {
        #expect(ItemSearch.results(for: "公司", in: [item("公司 VPN"), item("Other")]).map(\.title) == ["公司 VPN"])
    }

    @Test func noMatchReturnsEmpty() {
        #expect(ItemSearch.results(for: "zzz", in: [item("GitLab")]).isEmpty)
    }

    @Test func whitespaceQueryTreatedAsEmpty() {
        #expect(ItemSearch.results(for: "   ", in: [item("b"), item("a")]).map(\.title) == ["a", "b"])
    }
}
