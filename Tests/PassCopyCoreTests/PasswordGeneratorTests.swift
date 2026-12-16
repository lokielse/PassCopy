import Testing
@testable import PassCopyCore

@Suite struct PasswordGeneratorTests {
    @Test func defaultLengthIs20() {
        #expect(PasswordGenerator.generate().count == 20)
    }

    @Test func clampsLength() {
        #expect(PasswordGenerator.generate(length: 4).count == 8)
        #expect(PasswordGenerator.generate(length: 200).count == 64)
    }

    @Test func containsAllClasses() {
        for _ in 0..<200 {
            let p = PasswordGenerator.generate(length: 8)
            #expect(p.contains { $0.isLowercase })
            #expect(p.contains { $0.isUppercase })
            #expect(p.contains { $0.isNumber })
            #expect(p.contains(where: { PasswordGenerator.symbols.contains($0) }))
        }
    }

    @Test func noSymbolsWhenDisabled() {
        for _ in 0..<100 {
            #expect(!PasswordGenerator.generate(includeSymbols: false).contains(where: { PasswordGenerator.symbols.contains($0) }))
        }
    }

    @Test func onlyAllowedCharacters() {
        let allowed = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789" + PasswordGenerator.symbols)
        for _ in 0..<100 {
            #expect(PasswordGenerator.generate(length: 64).allSatisfy { allowed.contains($0) })
        }
    }
}
