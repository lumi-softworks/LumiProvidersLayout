#if os(macOS)
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import LayoutContentView

@Suite("ContentHostViewIdentity", .serialized)
@MainActor
struct ContentHostViewIdentityTests {

    @Test("setContentView 通知后内容刷新且不销毁重建底层 NSView")
    func contentUpdatesWithoutRecreatingNSView() {
        let counter = Counter()
        let provider = DefaultContentViewProviding()
        provider.setContentView(AnyView(ProbeLabel(text: "alpha", counter: counter)))

        let host = NSHostingView(rootView: provider.makeContentView())
        host.frame = NSRect(x: 0, y: 0, width: 500, height: 300)
        defer { host.removeFromSuperview() }

        pump(host)
        #expect(counter.makeCount >= 1)
        let originalField = counter.fields.first
        let makeCountAfterInitial = counter.makeCount

        provider.setContentView(AnyView(ProbeLabel(text: "beta", counter: counter)))
        pump(host)

        #expect(counter.makeCount == makeCountAfterInitial)
        #expect(counter.fields.last === originalField)
        #expect(originalField?.stringValue == "beta")
    }

    @Test("重复设置同内容触发通知也不重建底层 NSView")
    func repeatedSetDoesNotRebuildSubtree() {
        let counter = Counter()
        let provider = DefaultContentViewProviding()
        provider.setContentView(AnyView(ProbeLabel(text: "same", counter: counter)))

        let host = NSHostingView(rootView: provider.makeContentView())
        host.frame = NSRect(x: 0, y: 0, width: 500, height: 300)
        defer { host.removeFromSuperview() }

        pump(host)
        let initialMakeCount = counter.makeCount
        #expect(initialMakeCount >= 1)

        for _ in 0..<5 {
            provider.setContentView(AnyView(ProbeLabel(text: "same", counter: counter)))
        }
        pump(host)

        #expect(counter.makeCount == initialMakeCount)
        #expect(counter.fields.last?.stringValue == "same")
    }

    @Test("内容宿主不使用 revision 驱动的 id 修饰符")
    func contentHostDoesNotUseRevisionIDModifier() throws {
        let source = try String(
            contentsOf: sourceURL(fileName: "DefaultContentViewProviding.swift", subdir: "LayoutContentView"),
            encoding: .utf8
        )
        #expect(!source.contains(".id(observationRevision)"))
    }
}

private final class Counter {
    var makeCount = 0
    var fields: [NSTextField] = []
}

private struct ProbeLabel: View {
    let text: String
    let counter: Counter

    var body: some View {
        ProbeRepresentable(text: text, counter: counter)
    }
}

private struct ProbeRepresentable: NSViewRepresentable {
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

private func sourceURL(fileName: String, subdir: String) -> URL {
    URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // Tests/<Target>
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // repo root
        .appendingPathComponent("Sources/\(subdir)/\(fileName)")
}
#endif
