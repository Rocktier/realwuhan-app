import Foundation
import SwiftUI

enum FormattingHelpers {
    static func shortDateString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: date)
    }

    static func shortenedIfNeeded(_ string: String, maxLength: Int = 160) -> String {
        guard string.count > maxLength else { return string }
        let trimmed = string.prefix(maxLength - 1).trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed + "..."
    }

    static func renderedBodyText(_ markdown: String) -> Text {
        if let attributed = try? AttributedString(markdown: markdown) {
            return Text(attributed)
        }
        return Text(bodyText(from: markdown))
    }

    private static func bodyText(from markdown: String) -> String {
        let lines = markdown.split(separator: "\n", omittingEmptySubsequences: false)
        var paragraphs: [String] = []
        var current: [String] = []

        func flush() {
            let text = current.joined(separator: " ")
            if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                paragraphs.append(text)
            }
            current = []
        }

        for rawLine in lines {
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
            let isBullet = trimmed.count > 2 && (trimmed.hasPrefix("- ") || trimmed.hasPrefix("* "))
            let isNumbered = trimmed.count > 2 && trimmed.range(of: #"^\d+\.\s"#, options: .regularExpression) != nil

            if trimmed.isEmpty {
                flush()
                continue
            }

            if isBullet || isNumbered {
                let marker = isBullet ? "•" : "1."
                let content = trimmed
                    .replacingOccurrences(of: #"^[-*]\s+"#, with: "", options: .regularExpression)
                    .replacingOccurrences(of: #"^\d+\.\s+"#, with: "", options: .regularExpression)
                current.append("\(marker) \(content)")
                continue
            }

            current.append(trimmed)
        }

        flush()
        return paragraphs.joined(separator: "\n\n")
    }
}
