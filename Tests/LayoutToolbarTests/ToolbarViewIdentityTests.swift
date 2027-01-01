#if os(macOS)
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import LayoutToolbar

@Suite("ToolbarViewIdentity", .serialized)
@MainActor
struct ToolbarViewIdentityTests {

    @Test("工具栏重新注册后已有 item 不重建底层 NSView 且内容更新")
    func toolbarUpdateKeepsExistingNSViewIdentity() {
        let counterA = Counter()
        let counterB = Counter()
        let provider = DefaultToolbarProviding()
        provider.registerToolbarItems([
            ToolbarItem(id: "a", title: "A", placement: .leading, order: 1) {
                ProbeToolbarLabel(text: "first", counter: counterA)
            },
            ToolbarItem(id: "b", title: "B", placement: .trailing, order: 2) {
                ProbeToolbarLabel(text: "b-first", counter: counterB)
            },
        ])

        let host = NSHostingView(rootView: provider.makeToolbarView())
        host.frame = NSRect(x: 0, y: 0, width: 600, height: 80)
        defer { host.removeFromSuperview() }

        pump(host)
        #expect(counterA.makeCount >= 1)
        let fieldA = counterA.fields.last
        let makeCountA = counterA.makeCount

        provider.registerToolbarItems([
            ToolbarItem(id: "a", title: "A", placement: .leading, order: 1) {
                ProbeToolbarLabel(text: "second", counter: counterA)
            },
            ToolbarItem(id: "b", title: "B", placement: .trailing, order: 2) {
                ProbeToolbarLabel(text: "b-second", counter: counterB)
            },
        ])
        pump(host)

        #expect(counterA.makeCount == makeCountA)
        #expect(counterA.fields.last === fieldA)
        #expect(fieldA?.stringValue == "second")
    }

    @Test("工具栏不使用 revision 驱动的 id 修饰符")
    func toolbarDoesNotUseRevisionIDModifier() throws {
        let source = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("Sources/LayoutToolbar/DefaultToolbarProviding.swift"),
            encoding: .utf8
        )
        #expect(!source.contains(".id(observationRevision)"))
    }
}

private final class Counter {
    var makeCount = 0
    var fields: [NSTextField] = []
}

private struct ProbeToolbarLabel: View {
    let text: String
    let counter: Counter

    var body: some View {
        ProbeToolbarRepresentable(text: text, counter: counter)
    }
}

private struct ProbeToolbarRepresentable: NSViewRepresentable {
    let text: String
    let counter: Counter

    func makeNSView(context: Context) -> NSTextField {
        counter.makeCount += 1
        let field = NSTextField(labelWithString: text)
        counter.fields.append(field)
        return field
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        nsView.stringValue = text
    }
}

@MainActor
private func pump(_ host: NSView) {
    host.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.15))
    host.layoutSubtreeIfNeeded()
}
#endif
