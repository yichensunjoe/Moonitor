import AppKit

// Programmatic entry (no SwiftUI App lifecycle) so we fully control the
// menu-bar status item, the main NSWindow show/hide behavior, and the
// global main menu - matching codexU's "menu bar + main window" model.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
