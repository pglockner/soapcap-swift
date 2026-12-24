import Foundation

public enum RepeatNames {
    /// The labels a whole-word repeat is replaced for: the names. USERNAME
    /// is among them because the model sometimes takes a lone first name
    /// for one: in a test session "It's Mary. Mary. Okay." came out with the
    /// first Mary a USERNAME and the second left in.
    static let followed = Deidentifier.nameLabels

    /// A name tagged once is replaced everywhere it appears as a whole word.
    /// The model misses an occasional repeat ("the Sam dinner"), and one
    /// missed mention undoes the rest. A repeat has the label and the
    /// sureness of the surest finding of those words.
    public static func spans(in text: String, found: [Span]) -> [Span] {
        let names = Set(found.filter { followed.contains($0.label) }.map { text[$0.range] })
        var surest: [Substring: Span] = [:]
        var order: [Substring] = []
        for span in found where names.contains(text[span.range]) {
            let name = text[span.range]
            if surest[name] == nil { order.append(name) }
            if span.confidence > surest[name]?.confidence ?? -1 { surest[name] = span }
        }
        return order.flatMap { name -> [Span] in
            let pattern = #"(?<!\w)"# + NSRegularExpression.escapedPattern(for: String(name)) + #"(?!\w)"#
            guard let regex = try? NSRegularExpression(pattern: pattern), let from = surest[name] else { return [] }
            return Rules.matches(of: regex, in: text).map { Span($0, from.label, confidence: from.confidence) }
        }
    }
}
