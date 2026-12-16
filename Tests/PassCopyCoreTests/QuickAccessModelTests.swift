import Foundation
import Testing
@testable import PassCopyCore

@MainActor
@Suite struct QuickAccessModelTests {
    let pb = FakePasteboard()

    func makeModel() throws -> (QuickAccessModel, Session) {
        let url = makeTempDir().appendingPathComponent("vault.passcopy")
        let session = Session(file: VaultFile(url: url), keyStore: FakeKeyStore(), biometrics: FakeBiometrics(), iterations: 1_000)
        try session.createVault(masterPassword: "password1")
        try session.add(ItemDraft(title: "Alpha", password: "pa", username: "alice"))
        try session.add(ItemDraft(title: "Beta", password: "pb"))
        try session.add(ItemDraft(title: "Gamma", password: "pg"))
        let model = QuickAccessModel(session: session, clipboard: ClipboardManager(pasteboard: pb, sleep: { _ in try? await Task.sleep(for: .seconds(3600)) }))
        model.reset()
        return (model, session)
    }

    @Test func resetSelectsFirst() throws {
        let (m, _) = try makeModel()
        #expect(m.results.map(\.title) == ["Alpha", "Beta", "Gamma"])
        #expect(m.selectedIndex == 0)
        #expect(m.selectedItem?.title == "Alpha")
    }

    @Test func queryResetsSelection() throws {
        let (m, _) = try makeModel()
        m.moveDown()
        m.query = "a"
        #expect(m.selectedIndex == 0)
        m.query = ""
        #expect(m.results.count == 3)
    }

    @Test func settingSameQueryKeepsSelection() throws {
        let (m, _) = try makeModel()
        m.moveDown()
        m.query = m.query // e.g. a text field writing back an unchanged value
        #expect(m.selectedIndex == 1)
    }

    @Test func moveClampsAtEnds() throws {
        let (m, _) = try makeModel()
        m.moveUp()
        #expect(m.selectedIndex == 0)
        m.moveDown(); m.moveDown(); m.moveDown()
        #expect(m.selectedIndex == 2)
        m.select(index: 1)
        #expect(m.selectedItem?.title == "Beta")
    }

    @Test func copyPasswordCopiesAndMarksUsed() throws {
        let (m, s) = try makeModel()
        m.moveDown()
        #expect(m.perform(.copyPassword))
        #expect(pb.contents == "pb")
        #expect(s.items.first { $0.title == "Beta" }?.lastUsedAt != nil)
    }

    @Test func copyUsername() throws {
        let (m, _) = try makeModel()
        #expect(m.perform(.copyUsername))
        #expect(pb.contents == "alice")
    }

    @Test func copyUsernameEmptyIsNoOp() throws {
        let (m, _) = try makeModel()
        m.moveDown()
        #expect(!m.perform(.copyUsername))
        #expect(pb.contents == nil)
    }

    @Test func copyWithNoResultsIsNoOp() throws {
        let (m, _) = try makeModel()
        m.query = "zzz"
        #expect(m.selectedIndex == nil)
        #expect(m.selectedItem == nil)
        #expect(!m.perform(.copyPassword))
        m.moveDown()
        #expect(m.selectedIndex == nil)
        #expect(pb.contents == nil)
    }

    @Test func navigationCommandsReturnFalse() throws {
        let (m, _) = try makeModel()
        #expect(!m.perform(.moveDown))
        #expect(m.selectedIndex == 1)
        #expect(!m.perform(.swallow))
    }

    @Test func clearDropsDecryptedResults() throws {
        let (m, s) = try makeModel()
        s.lock()
        m.clear()
        #expect(m.results.isEmpty)
        #expect(m.selectedIndex == nil)
        #expect(m.query.isEmpty)
    }
}
