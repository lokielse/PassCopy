import Testing
@testable import PassCopyCore

@Test func draftRequiresTitleAndPassword() {
    #expect(ItemDraft(title: "VPN", password: "x").isValid)
    #expect(!ItemDraft(title: "  ", password: "x").isValid)
    #expect(!ItemDraft(title: "VPN", password: "").isValid)
}
