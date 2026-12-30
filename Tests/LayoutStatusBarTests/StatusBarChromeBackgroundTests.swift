#if canImport(AppKit)
import AppKit
import LumiUI
import SwiftUI
import Testing
@testable import LayoutStatusBar

@Suite("状态栏框架层背景", .serialized)
@MainActor
struct StatusBarChromeBackgroundTests {
    private static let deepColor = (r: CGFloat(16) / 255, g: CGFloat(42) / 255, b: CGFloat(68) / 255)
    private static let surfaceColor = (r: CGFloat(232) / 255, g: CGFloat(216) / 255, b: CGFloat(32) / 255)

    private struct LayerTheme: LumiUITheme {
        let id = "statusbar-layer-test"
        let name = "StatusBar Layer Test"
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

    @Test("状态栏背景使用框架层 theme.background 而非编辑器 theme.surface")
    func statusBarUsesChromeBackground() throws {
        let original = LumiUIThemeStore.shared.theme
        defer { setTheme(original) }
        setTheme(LayerTheme())

        let provider = DefaultStatusBarProviding()
        provider.registerStatusBarItems([
            StatusBarItem(id: "git", title: "main", placement: .leading) { Text("main") }
        ])

        let rep = try renderOffscreen(provider.makeStatusBarView(), width: 400, height: 28)
        let expected = NSColor(srgbRed: Self.deepColor.r, green: Self.deepColor.g, blue: Self.deepColor.b, alpha: 1)
        let surface = NSColor(srgbRed: Self.surfaceColor.r, green: Self.surfaceColor.g, blue: Self.surfaceColor.b, alpha: 1)
        for (x, y) in [(2, 14), (398, 14), (200, 4), (200, 24)] {
            let actual = try #require(rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
            let dExpected = abs(actual.redComponent - expected.redComponent)
                + abs(actual.greenComponent - expected.greenComponent)
                + abs(actual.blueComponent - expected.blueComponent)
            let dSurface = abs(actual.redComponent - surface.redComponent)
                + abs(actual.greenComponent - surface.greenComponent)
                + abs(actual.blueComponent - surface.blueComponent)
            #expect(dExpected < 0.04, "pixel (\(x),\(y)) should be chrome background, got \(actual)")
            #expect(dSurface > 0.3, "pixel (\(x),\(y)) must not use editor surface")
        }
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
