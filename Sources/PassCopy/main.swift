import AppKit

let app = NSApplication.shared
let arguments = CommandLine.arguments

if let index = arguments.firstIndex(of: "--snapshot"), arguments.indices.contains(index + 1) {
    app.setActivationPolicy(.accessory)
    MainActor.assumeIsolated {
        Snapshots.run(outputDirectory: URL(fileURLWithPath: arguments[index + 1]))
    }
    exit(0)
}

let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
