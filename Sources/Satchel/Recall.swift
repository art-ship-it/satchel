// Satchel · Recall.swift

import SwiftUI
import AppKit
import Foundation
import AVFoundation
import Speech
import PDFKit
import Vision
import ImageIO
import UserNotifications
import EventKit
import Contacts
import ApplicationServices
import CryptoKit
import Network
import UniformTypeIdentifiers

/// Limits that keep a conversation inside the model's memory, using nothing but Foundation so they can be tested alone.
enum ContextBudget {
    /// A cautious estimate of how many tokens a text takes: about three bytes per token. It over-counts ordinary English a little, which is the safe direction.
    static func estimateTokens(_ text: String) -> Int { (text.utf8.count + 2) / 3 }

    /// How much of the model's memory a chat is using: the estimated tokens, and that as a fraction from 0 to 1.
    /// `overheadTokens` stands for the standing instructions, memories and tool descriptions that go with every reply.
    static func usage(messageTokens: Int, summaryTokens: Int, overheadTokens: Int = 1500, contextTokens: Int) -> (used: Int, fraction: Double) {
        let used = max(0, messageTokens) + max(0, summaryTokens) + max(0, overheadTokens)
        return (used, min(1, Double(used) / Double(max(contextTokens, 1))))
    }

    /// Decides which messages fit. `messageTokens` runs oldest to newest. The newest message is always kept.
    /// `keepFrom` is the index of the oldest message that fits. If even the newest message is too big on its own,
    /// `newestLimit` says how many tokens of it can be kept.
    static func plan(systemTokens: Int, messageTokens: [Int], contextTokens: Int, replyReserve: Int = 1024) -> (keepFrom: Int, newestLimit: Int?) {
        guard !messageTokens.isEmpty else { return (0, nil) }
        let available = max(contextTokens - systemTokens - replyReserve, 512)
        let lastIndex = messageTokens.count - 1
        if messageTokens[lastIndex] > available { return (lastIndex, available) }
        var used = messageTokens[lastIndex]
        var start = lastIndex
        while start > 0, used + messageTokens[start - 1] <= available {
            start -= 1
            used += messageTokens[start]
        }
        return (start, nil)
    }

    /// Cuts the middle out of a long text, keeping the start and the end, so it fits in about `limit` tokens.
    static func shorten(_ text: String, toTokens limit: Int) -> String {
        guard estimateTokens(text) > limit else { return text }
        let marker = "\n\n[The middle of this message was left out to fit the model\u{2019}s memory.]\n\n"
        let total = max(limit * 3 - marker.utf8.count, 300)
        let headBytes = total * 6 / 10
        let tailBytes = total - headBytes
        var head = ""
        for character in text {
            if head.utf8.count + character.utf8.count > headBytes { break }
            head.append(character)
        }
        var tailReversed = ""
        for character in text.reversed() {
            if tailReversed.utf8.count + character.utf8.count > tailBytes { break }
            tailReversed.append(character)
        }
        return head + marker + String(tailReversed.reversed())
    }
}

/// Chooses which saved memories go with a message, and spots memories that look related to a new one.
enum MemoryRanking {
    private static let stopWords: Set<String> = [
        "the", "and", "for", "are", "but", "not", "you", "your", "with", "that", "this", "have", "has", "was", "were", "from",
        "they", "their", "what", "when", "where", "who", "how", "can", "could", "would", "should", "will", "about", "into",
        "than", "then", "them", "been", "being", "does", "did", "just", "also", "its", "his", "her", "our", "any", "all",
    ]

    private static func stem(_ word: String) -> String {
        var result = word
        for suffix in ["ing", "ed", "es", "s"] where result.count > suffix.count + 2 && result.hasSuffix(suffix) {
            result.removeLast(suffix.count)
            break
        }
        // "live", "lives", "lived" and "living" should all become the same stem.
        if result.count > 3 && result.hasSuffix("e") { result.removeLast() }
        return result
    }

    /// The meaningful words of a text, reduced to their stems. Chinese, Japanese and Korean text is split into characters.
    static func stems(_ text: String) -> Set<String> {
        var found = Set<String>()
        for word in text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted) where !word.isEmpty {
            if word.unicodeScalars.contains(where: { $0.value >= 0x2E80 }) {
                for character in word { found.insert(String(character)) }
            } else if word.count > 2 && !stopWords.contains(word) {
                found.insert(stem(word))
            }
        }
        return found
    }

    static func similarity(_ first: String, _ second: String) -> Double {
        let a = stems(first)
        let b = stems(second)
        let union = a.union(b).count
        return union == 0 ? 0 : Double(a.intersection(b).count) / Double(union)
    }

    /// A saved memory in the same category that overlaps a new one without being a duplicate, such as "Lives in London"
    /// and "Lives in Paris". Exact and near duplicates are handled elsewhere. Returns that memory's text.
    static func relatedMemory(to text: String, category: String, among existing: [(text: String, category: String)]) -> String? {
        var best: (text: String, score: Double)?
        for item in existing where item.category == category {
            let score = similarity(text, item.text)
            if score >= 0.3 && score < 0.8 && (best == nil || score > best!.score) { best = (item.text, score) }
        }
        return best?.text
    }

    private static func isBroad(_ query: String) -> Bool {
        let lowered = query.lowercased()
        return ["about me", "remember", "what do you know", "my memories", "everything you know"].contains { lowered.contains($0) }
    }

    /// Indices of the memories to send, best first. A small collection is sent whole. A larger one sends everything
    /// marked important plus whatever shares words with the message, within a size limit.
    static func select(_ items: [(text: String, importance: Int, updated: Date)], query: String,
                       sendAllUpTo: Int = 15, maxItems: Int = 24, tokenBudget: Int = 700) -> [Int] {
        let order = items.indices.sorted { (items[$0].importance, items[$0].updated) > (items[$1].importance, items[$1].updated) }
        if items.count <= sendAllUpTo { return order }
        let broad = isBroad(query)
        let limit = broad ? 40 : maxItems
        let budget = broad ? tokenBudget * 2 : tokenBudget
        let queryStems = stems(query)
        var chosen: [Int] = []
        var spent = 0
        func take(_ index: Int) {
            let cost = ContextBudget.estimateTokens(items[index].text) + 6
            if chosen.count < limit && spent + cost <= budget { chosen.append(index); spent += cost }
        }
        for index in order where items[index].importance >= 3 { take(index) }
        var scored: [(index: Int, score: Int)] = []
        for index in order where items[index].importance < 3 {
            let overlap = stems(items[index].text).intersection(queryStems).count
            if overlap > 0 || broad { scored.append((index, overlap * 10 + items[index].importance * 2)) }
        }
        scored.sort { $0.score > $1.score }
        for entry in scored { take(entry.index) }
        return chosen
    }
}

// MARK: - Action history (read-only view of Logs/actions.log)

enum DictationText {
    private static func words(_ text: String) -> [String] {
        text.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber && $0 != "'" }).map(String.init)
    }

    /// True when the recogniser has started a fresh phrase instead of extending the last one. After a pause it drops
    /// its earlier words, so the new text is much shorter and begins differently. A longer text, or one that begins
    /// the same way, is just the same phrase growing or being corrected, so it is never treated as new.
    static func startedNewPhrase(previous: String?, current: String) -> Bool {
        guard let previous = previous else { return false }
        let old = words(previous), new = words(current)
        guard old.count >= 3, !new.isEmpty else { return false }
        guard new.count + 1 < old.count else { return false }
        return new.first != old.first
    }
}
