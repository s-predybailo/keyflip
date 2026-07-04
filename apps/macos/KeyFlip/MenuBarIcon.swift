import AppKit
import SwiftUI

// Icon paths from Lucide (https://lucide.dev) — ISC License

/// Lucide `languages` — layout / locale switch.
struct LucideLanguages: Shape {
    func path(in rect: CGRect) -> Path {
        scaled(rect) { p in
            var path = Path()
            path.move(to: p(5, 8)); path.addLine(to: p(11, 14))
            path.move(to: p(4, 14)); path.addLine(to: p(10, 8)); path.addLine(to: p(12, 5))
            path.move(to: p(2, 5)); path.addLine(to: p(14, 5))
            path.move(to: p(7, 2)); path.addLine(to: p(8, 2))
            path.move(to: p(22, 22)); path.addLine(to: p(17, 12)); path.addLine(to: p(12, 22))
            path.move(to: p(14, 18)); path.addLine(to: p(20, 18))
            return path
        }
    }
}

/// Lucide `triangle-alert` — permissions / inactive state.
struct LucideTriangleAlert: Shape {
    func path(in rect: CGRect) -> Path {
        scaled(rect) { p in
            var path = Path()
            path.move(to: p(21.73, 18))
            path.addLine(to: p(13.73, 4))
            path.addLine(to: p(5.73, 18))
            path.closeSubpath()
            path.move(to: p(12, 9)); path.addLine(to: p(12, 13))
            path.move(to: p(12, 17)); path.addLine(to: p(12.01, 17))
            return path
        }
    }
}

private func scaled(_ rect: CGRect, draw: (@escaping (CGFloat, CGFloat) -> CGPoint) -> Path) -> Path {
    let scale = min(rect.width, rect.height) / 24
    let ox = rect.midX - 12 * scale
    let oy = rect.midY - 12 * scale
    let p: (CGFloat, CGFloat) -> CGPoint = { x, y in
        CGPoint(x: ox + x * scale, y: oy + y * scale)
    }
    return draw(p)
}

/// Renders Lucide icons as template NSImages for the menu bar.
@MainActor
enum MenuBarIconFactory {
    private static let pointSize: CGFloat = 18
    private static let stroke = StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round)
    private static var cache: [Bool: NSImage] = [:]

    static func image(isActive: Bool) -> NSImage {
        if let cached = cache[isActive] { return cached }

        let content: AnyView
        if isActive {
            content = AnyView(
                LucideLanguages()
                    .stroke(style: stroke)
                    .frame(width: pointSize, height: pointSize)
                    .foregroundStyle(Color.black)
            )
        } else {
            content = AnyView(
                LucideTriangleAlert()
                    .stroke(style: stroke)
                    .frame(width: pointSize, height: pointSize)
                    .foregroundStyle(Color.black)
            )
        }

        let renderer = ImageRenderer(content: content)
        renderer.isOpaque = false
        renderer.scale = 2

        let image: NSImage
        if let cgImage = renderer.cgImage {
            image = NSImage(cgImage: cgImage, size: NSSize(width: pointSize, height: pointSize))
        } else if let fallback = NSImage(systemSymbolName: isActive ? "character.book.closed" : "exclamationmark.triangle", accessibilityDescription: nil) {
            image = fallback
        } else {
            image = NSImage(size: NSSize(width: pointSize, height: pointSize))
        }

        image.isTemplate = true
        cache[isActive] = image
        return image
    }
}

struct MenuBarIcon: View {
    let isActive: Bool

    var body: some View {
        Image(nsImage: MenuBarIconFactory.image(isActive: isActive))
            .frame(width: 18, height: 18)
            .accessibilityLabel(isActive ? S.active : S.permissionsRequired)
    }
}
