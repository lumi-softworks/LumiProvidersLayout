#if os(macOS)
import AppKit
import Foundation
import SwiftUI
import Testing
@testable import LayoutActivityBar

@Suite("ActivityBarViewRefresh", .serialized)
@MainActor
struct ActivityBarViewRefreshTests {

    @Test("条目从 1 个变 2 个触发通知后 ActivityBar 显示出来")
    func observerNotificationRefreshesBarVisibility() {
        let provider = DefaultActivityBarProviding()
        provider.registerItems([
            ActivityBarItem(id: "one", title: "One", systemImage: "circle", order: 1)
        ])

        let host = NSHostingView(rootView: provider.makeActivityBarView())
        host.frame = NSRect(x: 0, y: 0, width: 200, height: 300)
        defer { host.removeFromSuperview() }

        pump(host)
        let widthWhenHidden = fittingWidth(of: host)
        #expect(widthWhenHidden == 0)

        provider.registerItems([
            ActivityBarItem(id: "one", title: "One", systemImage: "circle", order: 1),
            ActivityBarItem(id: "two", title: "Two", systemImage: "square", order: 2),
        ])
        pump(host)
        let widthWhenShown = fittingWidth(of: host)

        #expect(widthWhenShown > widthWhenHidden)
        #expect(widthWhenShown >= 47)
    }

    @Test("激活项切换触发通知后栏仍正常布局")
    func activateItemKeepsBarLaidOut() {
        let provider = DefaultActivityBarProviding()
        provider.registerItems([
            ActivityBarItem(id: "a", title: "A", systemImage: "circle", order: 1),
            ActivityBarItem(id: "b", title: "B", systemImage: "square", order: 2),
        ])
        let host = NSHostingView(rootView: provider.makeActivityBarView())
        host.frame = NSRect(x: 0, y: 0, width: 200, height: 300)
        defer { host.removeFromSuperview() }

        pump(host)
        provider.activateItem(id: "b")
        pump(host)

        #expect(provider.activeItemID == "b")
        #expect(fittingWidth(of: host) >= 47)
    }

    @Test("ActivityBar 不使用 revision 驱动的 id 修饰符")
    func activityBarDoesNotUseRevisionIDModifier() throws {
        let source = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("Sources/LayoutActivityBar/DefaultActivityBarProviding.swift"),
            encoding: .utf8
        )
        #expect(!source.contains(".id(observationRevision)"))
    }

    private func fittingWidth(of view: NSView) -> CGFloat {
        let fitting = view.fittingSize
        if fitting.width > 0 { return fitting.width }
        return view.subviews.first?.frame.width ?? 0
    }

    private func pump(_ host: NSView) {
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.15))
        host.layoutSubtreeIfNeeded()
    }
}
#endif
