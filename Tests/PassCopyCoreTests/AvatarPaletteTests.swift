import Testing
@testable import PassCopyCore

@Suite struct AvatarPaletteTests {
    @Test func stableIndexAcrossCalls() {
        #expect(AvatarPalette.index(for: "GitLab", count: 10) == AvatarPalette.index(for: "GitLab", count: 10))
        // FNV-1a 32-bit of "a" is 0xE40C292C.
        #expect(AvatarPalette.index(for: "a", count: 10) == Int(0xE40C292C % 10))
    }

    @Test func initialIsFirstGraphemeUppercased() {
        #expect(AvatarPalette.initial(for: "gitLab") == "G")
        #expect(AvatarPalette.initial(for: "  公司") == "公")
        #expect(AvatarPalette.initial(for: "") == "?")
    }
}
