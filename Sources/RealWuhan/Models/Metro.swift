import SwiftUI

struct MetroLine: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    let nameZh: String
    let colorHex: String
    let stations: [MetroStation]

    var color: Color {
        Color(hex: colorHex) ?? .gray
    }
}

struct MetroStation: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    let nameZh: String
    let lines: [String]
    let isInterchange: Bool
    let landmarks: [String]
}

struct MetroData: Codable {
    let lines: [MetroLine]
}

private extension Color {
    init?(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            return nil
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}