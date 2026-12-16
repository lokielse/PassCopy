import Testing
@testable import PassCopyCore

@MainActor
@Suite struct BiometricPromptGateTests {
    @Test func promptsOnlyAfterExplicitRequestPerSurface() {
        let gate = BiometricPromptGate()
        #expect(!gate.consume(.mainWindow)) // e.g. lock while the window is open: no prompt
        gate.request(.quickAccess)
        #expect(!gate.consume(.mainWindow))
        #expect(gate.consume(.quickAccess))
        #expect(!gate.consume(.quickAccess)) // one prompt per request
    }
}
