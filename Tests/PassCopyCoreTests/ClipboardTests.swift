import Testing
@testable import PassCopyCore

private actor SleepRecorder {
    var durations: [Duration] = []
    func record(_ d: Duration) { durations.append(d) }
}

@MainActor
@Suite struct ClipboardTests {
    @Test func clearsAfterDelayWhenUnchanged() async {
        let pb = FakePasteboard()
        let recorder = SleepRecorder()
        let manager = ClipboardManager(pasteboard: pb, sleep: { await recorder.record($0) })
        let task = manager.copy("secret")
        #expect(pb.contents == "secret")
        await task.value
        #expect(pb.contents == nil)
        #expect(await recorder.durations == [.seconds(30)])
    }

    @Test func doesNotClearIfUserCopiedSomethingElse() async {
        let pb = FakePasteboard()
        let manager = ClipboardManager(pasteboard: pb, sleep: { _ in
            await MainActor.run { _ = pb.writeSecret("user text") }
        })
        await manager.copy("secret").value
        #expect(pb.contents == "user text")
    }

    @Test func firstTimerDoesNotClearSecondValue() async {
        let pb = FakePasteboard()
        let neverGate = AsyncGate()
        let calls = CallCounter()
        // Only the first copy's timer fires; the second copy's timer never returns.
        let manager = ClipboardManager(pasteboard: pb, sleep: { _ in
            if await calls.next() > 0 { await neverGate.wait() }
        })
        let first = manager.copy("A")
        _ = manager.copy("B")
        await first.value
        #expect(pb.contents == "B")
    }
}

actor AsyncGate {
    private var isOpen = false
    private var waiters: [CheckedContinuation<Void, Never>] = []
    func wait() async {
        if isOpen { return }
        await withCheckedContinuation { waiters.append($0) }
    }
    func open() {
        isOpen = true
        waiters.forEach { $0.resume() }
        waiters = []
    }
}

actor CallCounter {
    private var count = 0
    func next() -> Int { defer { count += 1 }; return count }
}
