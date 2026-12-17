import Foundation

/// A match returned by `KumoneRegex`, shaped like the macOS 13 `Regex.Match`
/// fields the lyric parsers used: the full match text, its range, and the
/// numbered capture groups (1-based).
struct KumoneRegexMatch {
    let range: Range<String.Index>
    let full: String
    let groups: [String?]

    func group(_ index: Int) -> String? {
        let offset = index - 1
        return groups.indices.contains(offset) ? groups[offset] : nil
    }
}

/// `NSRegularExpression` wrapper for macOS 12, where Swift's `Regex` and
/// regex literals (`#/.../#`) are unavailable (macOS 13+).
struct KumoneRegex {
    private let regex: NSRegularExpression

    init(_ pattern: String, options: NSRegularExpression.Options = []) {
        // Patterns are compile-time constants; a failure is a programming error.
        self.regex = try! NSRegularExpression(pattern: pattern, options: options)
    }

    func matches(in string: String) -> [KumoneRegexMatch] {
        let ns = string as NSString
        let range = NSRange(location: 0, length: ns.length)
        return regex.matches(in: string, range: range).compactMap { result in
            guard let fullRange = Range(result.range, in: string) else { return nil }
            var groups: [String?] = []
            if result.numberOfRanges > 1 {
                for index in 1..<result.numberOfRanges {
                    let groupRange = result.range(at: index)
                    if groupRange.location != NSNotFound, let swiftRange = Range(groupRange, in: string) {
                        groups.append(String(string[swiftRange]))
                    } else {
                        groups.append(nil)
                    }
                }
            }
            return KumoneRegexMatch(range: fullRange, full: String(string[fullRange]), groups: groups)
        }
    }

    func firstMatch(in string: String) -> KumoneRegexMatch? {
        matches(in: string).first
    }
}