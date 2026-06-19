import SwiftUI

// MARK: — Design System: "Dopamine-Focused Minimalism"
// Built for ADHD minds — clean, light, with strategic dopamine hits of color.
//
// Primary:    #FF8C00  Spark Orange  — CTA, energy, action
// Success:    #82C91E  Dopamine Green — completion, done
// Background: #FBFBFA  Off-white     — easy on the eyes
// Text:       #1A1C1E  Near-black

extension Color {
    static var accent: Color { Color.accentColor }

    // Surfaces
    static let dsBackground        = Color(hex: "FBFBFA")  // off-white canvas
    static let dsSurface           = Color(hex: "FBFBFA")
    static let dsSurfaceLow        = Color(hex: "FFFFFF")  // white cards
    static let dsSurfaceHigh       = Color(hex: "F1F3F5")  // inactive / muted
    static let dsSurfaceHighest    = Color(hex: "D9DAD8")  // dim / dividers

    // Brand
    static let dsPrimary           = Color(hex: "FF8C00")  // Spark Orange
    static let dsSecondary         = Color(hex: "FFB84D")  // Light Orange
    static let dsSuccess           = Color(hex: "82C91E")  // Dopamine Green
    static let dsOnPrimary         = Color(hex: "FFFFFF")  // white on orange

    // Text
    static let dsOnBackground      = Color(hex: "1A1C1E")  // near-black
    static let dsOnSurfaceVariant  = Color(hex: "4A4748")  // secondary text
    static let dsOutlineVariant    = Color(hex: "D9DAD8")  // borders

    // Accent tints
    static let dsAccentBlue        = Color(hex: "E7F5FF")  // calm / flow state
    static let dsAccentGray        = Color(hex: "F1F3F5")  // inactive
}

extension ShapeStyle where Self == Color {
    static var accent: Color { Color.accentColor }
}

// MARK: — Hex initializer
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: .alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double(int         & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
