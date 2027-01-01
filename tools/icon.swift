// mkdir -p build && swiftc -parse-as-library Sources/Logo.swift tools/icon.swift -o build/icon && build/icon
import AppKit
import SwiftUI

@main
struct Icon {
    @MainActor
    static func main() throws {
        let renderer = ImageRenderer(content:
            Logo()
                .frame(width: 820, height: 820)
                .frame(width: 1024, height: 1024)
                .background(Color(red: 0.02, green: 0.035, blue: 0.055)))
        renderer.isOpaque = true
        guard let image = renderer.cgImage,
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
            fatalError("could not render the icon")
        }
        try png.write(to: URL(fileURLWithPath: "Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"))
    }
}
