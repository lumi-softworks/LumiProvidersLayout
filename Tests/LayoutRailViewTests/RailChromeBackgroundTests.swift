#if canImport(AppKit)
import AppKit
import LumiUI
import SwiftUI
import Testing
@testable import LayoutRailView

@Suite("Rail 框架层背景分层", .serialized)
@MainActor
struct RailChromeBackgroundTests {
    private static let deepColor = (r: CGFloat(16) / 255, g: CGFloat(42) / 255, b: CGFloat(68) / 255)
    private static let surfaceColor = (r: CGFloat(232) / 255, g: CGFloat(216) / 255, b: CGFloat(32) / 255)

    private struct LayerTheme: LumiUITheme {
        let id = "rail-layer-test"
        let name = "Rail Layer Test"
        let primary = Color(red: 0, green: 0.478, blue: 0.8)
        let primarySecondary = Color(red: 0, green: 0.478, blue: 0.8)
        let textPrimary = Color.white
        let textSecondary = Color.gray
        let textTertiary = Color.gray
        let textDisabled = Color.gray
        let background = Color(red: 16.0 / 255.0, green: 42.0 / 255.0, blue: 68.0 / 255.0)
        let surface = Color(red: 232.0 / 255.0, green: 216.0 / 255.0, blue: 32.0 / 255.0)
        let elevatedSurface = Color.gray
        let overlay = Color.gray
        let divider = Color.gray
        let success = Color.green
        let warning = Color.yellow
        let error = Color.red
        let info = Color.blue
    }

    @Test("标签栏模式的侧栏主体与标签条均使用框架层 theme.background 而非 theme.surface")
    func railWithTabsUsesChromeBackground() throws {
        let original = LumiUIThemeStore.shared.theme
        defer { setTheme(original) }
        setTheme(LayerTheme())

        let provider = DefaultRailViewProviding()
        provider.registerTabs([
            RailTabItem(id: "files", category: .fileTree, title: "Files", systemImage: "folder") { Color.clear },
            RailTabItem(id: "search", category: .general, title: "Search", systemImage: "magnifyingglass") { Color.clear },
        ])

        let rep = try renderOffscreen(provider.makeRailView(), width: 320, height: 400)
        for (x, y) in [(6, 200), (314, 200), (314, 20), (314, 380)] {
            try assertPixelMatchesChrome(rep, x: x, y: y)
        }
    }

    @Test("分区模式的侧栏主体使用框架层 theme.background 而非 theme.surface")
    func railWithSectionsUsesChromeBackground() throws {
        let original = LumiUIThemeStore.shared.theme
        defer { setTheme(original) }
        setTheme(LayerTheme())

        let provider = DefaultRailViewProviding()
        provider.registerSections([
            RailSectionItem(id: "explorer", order: 0) { Color.clear }
        ])

        let rep = try renderOffscreen(provider.makeRailView(), width: 320, height: 400)
        for (x, y) in [(6, 200), (314, 200), (160, 390)] {
            try assertPixelMatchesChrome(rep, x: x, y: y)
        }
    }

    private func assertPixelMatchesChrome(_ rep: NSBitmapImageRep, x: Int, y: Int) throws {
        let expected = NSColor(srgbRed: Self.deepColor.r, green: Self.deepColor.g, blue: Self.deepColor.b, alpha: 1)
        let surface = NSColor(srgbRed: Self.surfaceColor.r, green: Self.surfaceColor.g, blue: Self.surfaceColor.b, alpha: 1)
        let actual = try #require(rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
        #expect(colorDistance(actual, expected) < 0.04, "pixel (\(x),\(y)) should be chrome background, got \(actual)")
        #expect(colorDistance(actual, surface) > 0.3, "pixel (\(x),\(y)) must not fall back to editor surface")
    }

    private func colorDistance(_ a: NSColor, _ b: NSColor) -> CGFloat {
        abs(a.redComponent - b.redComponent)
            + abs(a.greenComponent - b.greenComponent)
            + abs(a.blueComponent - b.blueComponent)
    }

    private func renderOffscreen(_ view: AnyView, width: Int, height: Int) throws -> NSBitmapImageRep {
        let hostingView = NSHostingView(rootView: view)
        hostingView.frame = NSRect(x: 0, y: 0, width: width, height: height)
        hostingView.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.15))
        hostingView.layoutSubtreeIfNeeded()
        defer { hostingView.removeFromSuperview() }

        let rep = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ))
        rep.size = NSSize(width: CGFloat(width), height: CGFloat(height))
        hostingView.cacheDisplay(in: NSRect(x: 0, y: 0, width: width, height: height), to: rep)
        return rep
    }
}
#endif
