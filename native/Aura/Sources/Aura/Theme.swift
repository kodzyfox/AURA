import SwiftUI
import AppKit

struct Theme {
    /// Dynamic accent colour — updated by AccentColorManager whenever the user
    /// picks a new colour. Stored as nonisolated(unsafe) so SwiftUI views,
    /// AppKit draw methods, and other nonisolated contexts can read it freely.
    nonisolated(unsafe) static var accent: Color = AccentColorManager.loadColorSync()

    static let accentSecondary = Color(red: 0.85, green: 0.27, blue: 0.94)
    static let magenta = accentSecondary
    static let accentBlue = Color(red: 0.23, green: 0.51, blue: 0.96)
    static var accentHover: Color { accent.opacity(0.86) }
    static let green = Color(red: 0.30, green: 0.72, blue: 0.50)
    static let orange = Color(red: 0.82, green: 0.49, blue: 0.25)
    static let yellow = Color(red: 0.78, green: 0.64, blue: 0.27)

    static var accentGradient: LinearGradient {
        LinearGradient(
            colors: [accent, accentSecondary],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static var auraGlowGradient: LinearGradient {
        LinearGradient(
            colors: [accent.opacity(0.85), accentSecondary.opacity(0.85), accentBlue.opacity(0.85)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    static var background: Color {
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(red: 0.043, green: 0.047, blue: 0.058, alpha: 1)
                : NSColor(red: 0.95, green: 0.95, blue: 0.94, alpha: 1)
        }))
    }

    static var sidebarBackground: Color {
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(red: 0.031, green: 0.035, blue: 0.043, alpha: 1)
                : NSColor(red: 0.91, green: 0.91, blue: 0.90, alpha: 1)
        }))
    }

    static var cardBackground: Color {
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(red: 0.075, green: 0.082, blue: 0.096, alpha: 1)
                : NSColor(white: 1, alpha: 1)
        }))
    }

    static var cardBorder: Color {
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(white: 1, alpha: 0.09)
                : NSColor(white: 0, alpha: 0.10)
        }))
    }
    
    static var textPrimary: Color {
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(red: 0.92, green: 0.92, blue: 0.91, alpha: 1)
                : NSColor(red: 0.12, green: 0.12, blue: 0.13, alpha: 1)
        }))
    }
    
    static var textSecondary: Color {
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(red: 0.67, green: 0.68, blue: 0.70, alpha: 1)
                : NSColor(red: 0.37, green: 0.38, blue: 0.40, alpha: 1)
        }))
    }
    
    static var textTertiary: Color {
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(red: 0.47, green: 0.48, blue: 0.50, alpha: 1)
                : NSColor(red: 0.50, green: 0.51, blue: 0.52, alpha: 1)
        }))
    }
}
