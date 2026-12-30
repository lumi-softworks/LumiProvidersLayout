// swift-tools-version: 6.0
import PackageDescription

/// 布局契约 Provider 集合（从 LumiProviders 拆出）。
///
/// 只放「布局相关」的 Provider 契约与默认实现：根视图、侧栏、工具栏、活动栏、
/// 内容区、状态栏、移动端标签栏、菜单栏、Toast、语义槽位、Logo。
/// 实现型插件（如 PluginToolbar）仍留在 LumiProviders，因此本包不依赖 LumiProviders。
let package = Package(
    name: "LumiProvidersLayout",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
        .visionOS(.v1)
    ],
    products: [
        .library(name: "LayoutActivityBar", targets: ["LayoutActivityBar"]),
        .library(name: "LayoutContentView", targets: ["LayoutContentView"]),
        .library(name: "LayoutLogo", targets: ["LayoutLogo"]),
        .library(name: "LayoutMenuBar", targets: ["LayoutMenuBar"]),
        .library(name: "LayoutMobileTabBar", targets: ["LayoutMobileTabBar"]),
        .library(name: "LayoutRailView", targets: ["LayoutRailView"]),
        .library(name: "LayoutRootView", targets: ["LayoutRootView"]),
        .library(name: "LayoutSlots", targets: ["LayoutSlots"]),
        .library(name: "LayoutStatusBar", targets: ["LayoutStatusBar"]),
        .library(name: "LayoutToast", targets: ["LayoutToast"]),
        .library(name: "LayoutToolbar", targets: ["LayoutToolbar"]),
    ],
    dependencies: [
        .package(url: "https://github.com/lumi-softworks/LumiUI.git", from: "1.11.1"),
        .package(url: "https://github.com/lumi-softworks/LumiLocalization.git", from: "1.0.1"),
        .package(url: "https://github.com/lumi-softworks/LumiKernel.git", from: "1.1.0"),
    ],
    targets: [
        .target(
            name: "LayoutActivityBar",
            dependencies: [
                .product(name: "LumiUI", package: "LumiUI"),
                .product(name: "LumiLocalizationKit", package: "LumiLocalization"),
            ],
            resources: [.process("../../Resources/Localizable.xcstrings")]
        ),
        .target(
            name: "LayoutContentView",
            dependencies: [
                .product(name: "LumiLocalizationKit", package: "LumiLocalization"),
                .product(name: "LumiUI", package: "LumiUI"),
            ],
            resources: [.process("../../Resources/Localizable.xcstrings")]
        ),
        .target(name: "LayoutLogo"),
        .target(name: "LayoutMenuBar"),
        .target(name: "LayoutMobileTabBar"),
        .target(
            name: "LayoutRailView",
            dependencies: [.product(name: "LumiUI", package: "LumiUI")]
        ),
        .target(
            name: "LayoutRootView",
            dependencies: ["LayoutRailView"]
        ),
        .target(name: "LayoutSlots"),
        .target(
            name: "LayoutStatusBar",
            dependencies: [.product(name: "LumiUI", package: "LumiUI")]
        ),
        .target(name: "LayoutToast"),
        .target(
            name: "LayoutToolbar",
            dependencies: [.product(name: "LumiUI", package: "LumiUI")]
        ),

        .testTarget(
            name: "LayoutActivityBarTests",
            dependencies: ["LayoutActivityBar"]
        ),
        .testTarget(
            name: "LayoutContentViewTests",
            dependencies: ["LayoutContentView"]
        ),
        .testTarget(
            name: "LayoutLogoTests",
            dependencies: ["LayoutLogo"]
        ),
        .testTarget(
            name: "LayoutMenuBarTests",
            dependencies: [
                "LayoutMenuBar",
                .product(name: "KernelCore", package: "LumiKernel"),
            ]
        ),
        .testTarget(
            name: "LayoutMobileTabBarTests",
            dependencies: ["LayoutMobileTabBar"]
        ),
        .testTarget(
            name: "LayoutRailViewTests",
            dependencies: ["LayoutRailView", .product(name: "LumiUI", package: "LumiUI")]
        ),
        .testTarget(
            name: "LayoutRootViewTests",
            dependencies: ["LayoutRootView", "LayoutRailView"]
        ),
        .testTarget(
            name: "LayoutSlotsTests",
            dependencies: ["LayoutSlots"]
        ),
        .testTarget(
            name: "LayoutStatusBarTests",
            dependencies: ["LayoutStatusBar", .product(name: "LumiUI", package: "LumiUI")]
        ),
        .testTarget(
            name: "LayoutToastTests",
            dependencies: ["LayoutToast"]
        ),
        .testTarget(
            name: "LayoutToolbarTests",
            dependencies: ["LayoutToolbar"]
        ),
    ]
)
