import CoreServices
import Foundation
import NaturalLanguage

struct LookupPhrase {
  let term: String
  let ranges: [NSRange]
  let canonical: String

  init(_ token: String, in text: String, offset: Int) {
    let original = text as NSString
    let hit = NSRange(location: offset, length: token.utf16.count)
    let tagger = NLTagger(tagSchemes: [.lemma, .lexicalClass])
    tagger.string = text
    var words: [(range: NSRange, form: String, lemma: String, pos: NLTag?)] = []
    text.enumerateSubstrings(in: text.startIndex..., options: .byWords) { part, r, _, _ in
      guard let part else { return }
      let pos = tagger.tag(at: r.lowerBound, unit: .word, scheme: .lexicalClass).0
      let lemma = tagger.tag(at: r.lowerBound, unit: .word, scheme: .lemma).0?.rawValue
      words.append((NSRange(r, in: text), part.lowercased(), lemma ?? part.lowercased(), pos))
    }
    var best = (score: 0, span: hit, key: token)
    if let index = words.firstIndex(where: { NSIntersectionRange(hit, $0.range).length > 0 }) {
      for start in max(0, index - 5)...index {
        let first = words[start]
        var parts = [first.form]
        for end in (start + 1)..<min(start + 6, words.count) {
          let last = words[end]
          let gap = NSRange(
            location: NSMaxRange(words[end - 1].range),
            length: last.range.location - NSMaxRange(words[end - 1].range))
          guard original.substring(with: gap).allSatisfy({ $0.isWhitespace }) else { break }
          if first.pos == .noun && last.pos == .verb { break }
          parts.append(last.form)
          if end < index { continue }
          let span = NSUnionRange(first.range, last.range)
          var variants = [parts.joined(separator: " ")]
          if first.lemma != first.form {
            variants.append(([first.lemma] + parts.dropFirst()).joined(separator: " "))
          }
          for candidate in variants {
            let match = DCSGetTermRangeInString(nil, candidate as CFString, 0)
            let exact = match.location == 0 && match.length == candidate.utf16.count
            let particle = first.pos == .verb && words[start + 1].pos == .particle
            let extended =
              particle && end == start + 2 && last.pos == .preposition
              && match.length == candidate.utf16.count - last.form.utf16.count - 1
            guard exact || extended else { continue }
            let score = parts.count * 10 + (particle ? 15 : 0) + (first.pos == .verb ? 3 : 0)
            if score > best.score { best = (score, span, candidate) }
          }
        }
      }
    }
    if best.score == 0, let i = words.firstIndex(where: { $0.range == hit }) {
      for j in max(0, i - 6)...i where words[j].pos == .verb {
        for k in (j + 1)..<min(j + 7, words.count) {
          let last = words[k]
          if last.pos == .verb || last.pos == .conjunction { break }
          guard k > j + 1, j == i || k == i, last.pos == .particle || last.pos == .adverb else {
            continue
          }
          let gap = words[(j + 1)..<k]
          guard gap.contains(where: { $0.pos == .noun || $0.pos == .pronoun }),
            !gap.contains(where: { $0.pos == .preposition || $0.pos == .particle }),
            original.substring(with: NSUnionRange(words[j].range, last.range)).rangeOfCharacter(
              from: .punctuationCharacters) == nil
          else { continue }
          let key = words[j].lemma + " " + last.form
          let match = DCSGetTermRangeInString(nil, key as CFString, 0)
          guard match.location == 0, match.length == key.utf16.count else { continue }
          ranges = [words[j].range, last.range]
          term = ranges.map { original.substring(with: $0) }.joined(separator: " ")
          canonical = key
          return
        }
      }
    }
    ranges = [best.span]
    let range = best.span
    term = NSMaxRange(range) <= original.length ? original.substring(with: range) : token
    canonical = best.key
  }
}
