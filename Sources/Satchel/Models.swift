// Satchel · Models.swift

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
import ApplicationServices
import CryptoKit
import Network
import UniformTypeIdentifiers

struct ChatMessage: Identifiable, Codable {

    var id = UUID()

    var role: String

    var content: String

    var date = Date()

    /// Files, pictures or long pasted text sent with this message (shown as cards above it).
    var attachments: [MessageAttachment]?

    /// The text the model read from those attachments. It is sent to the model but never shown in the chat.
    var hiddenContext: String?

}

struct Conversation: Identifiable, Codable {

    var id = UUID()

    var title: String

    var updated = Date()

    var messages: [ChatMessage] = []

    /// Things the user asked Satchel to remember for this chat only.
    var notes: [String] = []
    /// A running summary of the older messages that no longer fit in the model's window.
    var summary: String = ""
    /// How many messages (from the start) the summary already covers.
    var summarisedCount: Int = 0
    /// Pinned chats stay at the top of the sidebar.
    var pinned: Bool = false

    /// Pinned chats first, then the most recently used.
    static func sidebarOrder(_ a: Conversation, _ b: Conversation) -> Bool {
        if a.pinned != b.pinned { return a.pinned }
        return a.updated > b.updated
    }

    init(title: String) {
        self.title = title
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, updated, messages, notes, summary, summarisedCount, pinned
    }

    // Older history files have no notes or summary, so every new field is optional on read.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? "Conversation"
        updated = try container.decodeIfPresent(Date.self, forKey: .updated) ?? Date()
        messages = try container.decodeIfPresent([ChatMessage].self, forKey: .messages) ?? []
        notes = try container.decodeIfPresent([String].self, forKey: .notes) ?? []
        summary = try container.decodeIfPresent(String.self, forKey: .summary) ?? ""
        summarisedCount = try container.decodeIfPresent(Int.self, forKey: .summarisedCount) ?? 0
        pinned = try container.decodeIfPresent(Bool.self, forKey: .pinned) ?? false
    }

}

/// Turns a chat into text that can be copied, saved or shared.
enum ChatExport {
    static func markdown(_ chat: Conversation) -> String {
        var lines: [String] = ["# " + chat.title, ""]
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        lines.append("_" + formatter.string(from: chat.updated) + "_")
        lines.append("")
        for message in chat.messages where message.role == "user" || message.role == "assistant" {
            var body = message.content.trimmingCharacters(in: .whitespacesAndNewlines)
            if let attachments = message.attachments, !attachments.isEmpty {
                let names = attachments.map { $0.name }.joined(separator: ", ")
                body = (body.isEmpty ? "" : body + "\n\n") + "_Attached: " + names + "_"
            }
            if body.isEmpty { continue }
            lines.append(message.role == "user" ? "**You**" : "**Assistant**")
            lines.append("")
            lines.append(body)
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    /// A file name that is safe to save: no slashes or colons, never empty.
    static func fileName(for chat: Conversation) -> String {
        let bad = CharacterSet(charactersIn: "/\\:*?\"<>|\n\r\t")
        let cleaned = chat.title.components(separatedBy: bad).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        let base = cleaned.isEmpty ? "Chat" : String(cleaned.prefix(60))
        return base + ".md"
    }
}

/// Brings memories over from another assistant. Everything here runs on this Mac and nothing is sent anywhere.
enum MemoryImport {
    struct Candidate: Identifiable, Equatable {
        let id = UUID()
        var text: String
        var category: String
        var keep: Bool
        var alreadySaved: Bool
        static func == (lhs: Candidate, rhs: Candidate) -> Bool {
            lhs.text == rhs.text && lhs.category == rhs.category && lhs.keep == rhs.keep && lhs.alreadySaved == rhs.alreadySaved
        }
    }

    /// The question to paste into the other assistant.
    static let promptForOtherAssistant = "I am moving to a different AI assistant and want to bring over what you know about me. Please list everything you remember about me from our conversations and from your saved memory: my name, where I live, my background and work, my interests, how I like you to answer, projects I am working on, and people I have mentioned. Write one fact per line as a short bullet that starts with \"- \". Group the bullets under plain headings such as Identity, Preferences, People, Work and Projects. Include only things you actually know, do not guess, and write nothing before or after the list."

    static let maxItems = 300
    static let maxLength = 400

    private static let introPhrases = ["here is", "here's", "here are", "sure", "certainly", "of course", "below is", "below are", "hope this helps", "let me know"]

    private static func isIntro(_ lowered: String) -> Bool {
        introPhrases.contains { phrase in
            lowered == phrase || [" ", ",", "!", ".", ":"].contains { lowered.hasPrefix(phrase + $0) }
        }
    }

    /// Splits pasted text (or the text of a file) into separate facts, each with a guessed category.
    static func parse(_ raw: String) -> [(text: String, category: String)] {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let lines: [String]
        if trimmed.hasPrefix("{") || trimmed.hasPrefix("["),
           let data = trimmed.data(using: .utf8),
           let object = try? JSONSerialization.jsonObject(with: data) {
            lines = jsonStrings(object, depth: 0).flatMap { $0.components(separatedBy: "\n") }
        } else {
            lines = trimmed.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        }
        var results: [(text: String, category: String)] = []
        var seen = Set<String>()
        var headingCategory: String?
        var insideCode = false
        for rawLine in lines {
            var line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("```") { insideCode.toggle(); continue }
            if insideCode || line.isEmpty { continue }
            if line.allSatisfy({ "-_*=# ".contains($0) }) { continue }
            if let heading = headingText(line) {
                headingCategory = category(forHeading: heading)
                continue
            }
            line = stripBullet(line)
            line = line.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "__", with: "")
            line = stripDatePrefix(line).trimmingCharacters(in: .whitespacesAndNewlines)
            let lowered = line.lowercased()
            if line.hasSuffix(":") && line.count < 80 {
                // A line such as "Work:" starts a new group. A lead-in such as "Here is what I know:" is ignored.
                if !isIntro(lowered) { headingCategory = category(forHeading: String(line.dropLast())) }
                continue
            }
            if line.count < 8 { continue }
            if isIntro(lowered) && line.count < 60 { continue }
            for piece in split(line) {
                let key = piece.lowercased()
                if seen.contains(key) { continue }
                seen.insert(key)
                results.append((piece, headingCategory ?? guessCategory(piece)))
                if results.count >= maxItems { return results }
            }
        }
        return results
    }

    private static func headingText(_ line: String) -> String? {
        if line.hasPrefix("#") {
            let text = line.drop(while: { $0 == "#" }).trimmingCharacters(in: .whitespaces)
            return text.isEmpty ? nil : text
        }
        if line.hasPrefix("**") && line.hasSuffix("**") && line.count < 60 && !line.dropFirst(2).dropLast(2).contains("**") {
            return String(line.dropFirst(2).dropLast(2)).trimmingCharacters(in: CharacterSet(charactersIn: ": "))
        }
        return nil
    }

    private static func stripBullet(_ line: String) -> String {
        var text = line
        for marker in ["- [ ] ", "- [x] ", "- ", "* ", "• ", "– ", "— ", "+ "] where text.hasPrefix(marker) {
            text = String(text.dropFirst(marker.count))
            break
        }
        // Numbered lists: "1. " or "12) "
        var digits = 0
        for character in text { if character.isNumber && digits < 3 { digits += 1 } else { break } }
        if digits > 0 {
            let rest = text.dropFirst(digits)
            if rest.hasPrefix(". ") || rest.hasPrefix(") ") { text = String(rest.dropFirst(2)) }
        }
        return text.trimmingCharacters(in: .whitespaces)
    }

    /// Removes a leading date such as "[2024-05-01]" or "2024-05-01:".
    private static func stripDatePrefix(_ line: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: "^[\\[(]?\\d{4}-\\d{2}-\\d{2}[\\])]?\\s*[:\\-–]?\\s*") else { return line }
        let range = NSRange(location: 0, length: (line as NSString).length)
        return regex.stringByReplacingMatches(in: line, range: range, withTemplate: "")
    }

    /// Long paragraphs become one memory per sentence. Very short pieces are dropped.
    private static func split(_ line: String) -> [String] {
        if line.count <= maxLength { return [line] }
        var pieces: [String] = []
        var current = ""
        for character in line {
            current.append(character)
            if (character == "." || character == "!" || character == "?") && current.count >= 12 {
                pieces.append(current.trimmingCharacters(in: .whitespaces))
                current = ""
            }
        }
        if current.trimmingCharacters(in: .whitespaces).count >= 12 { pieces.append(current.trimmingCharacters(in: .whitespaces)) }
        return pieces.map { String($0.prefix(maxLength)) }.filter { $0.count >= 8 }
    }

    /// The text found under the usual memory-like keys of a JSON file. Ids and dates are ignored.
    private static func jsonStrings(_ value: Any, depth: Int) -> [String] {
        if depth > 8 { return [] }
        if let text = value as? String { return [text] }
        if let list = value as? [Any] { return list.flatMap { jsonStrings($0, depth: depth + 1) } }
        if let dictionary = value as? [String: Any] {
            let keys = ["memory", "memories", "text", "content", "fact", "facts", "value", "summary", "note", "notes"]
            var found: [String] = []
            for key in keys { if let inner = dictionary[key] { found += jsonStrings(inner, depth: depth + 1) } }
            if found.isEmpty {
                for (_, inner) in dictionary where inner is [Any] || inner is [String: Any] { found += jsonStrings(inner, depth: depth + 1) }
            }
            return found
        }
        return []
    }

    static func category(forHeading heading: String) -> String? {
        let text = heading.lowercased()
        if text.contains("identity") || text.contains("about") || text.contains("personal") || text.contains("background") { return "Identity" }
        if text.contains("prefer") || text.contains("style") || text.contains("like") || text.contains("interest") { return "Preferences" }
        if text.contains("people") || text.contains("family") || text.contains("friend") || text.contains("relationship") { return "People" }
        if text.contains("project") { return "Projects" }
        if text.contains("work") || text.contains("career") || text.contains("job") || text.contains("professional") { return "Work" }
        return nil
    }

    static func guessCategory(_ text: String) -> String {
        let lowered = " " + text.lowercased() + " "
        func has(_ words: [String]) -> Bool { words.contains { lowered.contains($0) } }
        if has([" my name", " is called", " lives in ", " live in ", " born ", " years old", " lives at"]) { return "Identity" }
        if has([" prefers ", " prefer ", " likes ", " like ", " loves ", " love ", " favourite", " favorite", " dislikes", " hates ", " enjoys ", " wants answers"]) { return "Preferences" }
        if has([" wife", " husband", " partner", " son ", " daughter", " mother", " father", " brother", " sister", " friend", " colleague", " boss "]) { return "People" }
        if has([" project", " building ", " is developing", " app called", " website"]) { return "Projects" }
        if has([" works ", " work as", " job", " company", " career", " manager", " school", " teacher", " ceo ", " engineer"]) { return "Work" }
        return "General"
    }
}

/// Short commands typed in the message box that expand into a full request, such as /recap.
enum SlashShortcuts {
    static let all: [(command: String, meaning: String, prompt: String)] = [
        ("/recap", "Recap this chat", "Give me a short recap of this conversation so far: the main points, and anything still open."),
        ("/todo", "List action items", "List the action items from this conversation as a short checklist. If there are none, say so."),
        ("/simpler", "Explain more simply", "Explain your last answer again in simpler words, as if to someone new to the subject."),
        ("/shorter", "Make it shorter", "Make your last answer shorter. Keep only what matters most."),
        ("/longer", "Add more detail", "Expand your last answer with more detail and an example."),
        ("/continue", "Carry on", "Please continue.")
    ]

    /// The full request for a message that is exactly one of the commands, or nil for anything else.
    static func expand(_ text: String) -> String? {
        let command = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return all.first { $0.command == command }?.prompt
    }
}

struct MemoryItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    var category: String = "General"
    var importance: Int = 2          // 1 = low, 2 = normal, 3 = high
    var created = Date()
    var updated = Date()
}

enum MemoryCategory {
    static let all = ["Identity", "Preferences", "People", "Work", "Projects", "General"]
}
// MARK: - Helpers added in v3 (web, documents, voice server, notifications)

extension String {
    var trimmedText: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

struct AttachedImage: Identifiable {
    let id = UUID()
    let name: String
    let base64: String
}

struct InstalledModel: Identifiable, Equatable {
    let name: String
    let sizeBytes: Int64
    var id: String { name }
    var sizeText: String { ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file) }
}

struct ModelSuggestion: Identifiable {
    let tag: String
    let role: String
    let note: String
    let size: String
    var id: String { tag }
}

struct WebSource: Equatable {
    var title: String
    var url: String
    var snippet: String
    var excerpt: String = ""
    var host: String {
        let name = URL(string: url)?.host ?? url
        return name.hasPrefix("www.") ? String(name.dropFirst(4)) : name
    }
}

/// A file, picture or long piece of pasted text that was sent with a message.
/// Only a small preview is stored here; the full text the model read is kept in ChatMessage.hiddenContext.
struct MessageAttachment: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var kind: String            // "image", "file", "text" or "generated"
    var detail: String = ""
    var preview: String = ""
    var thumbnail: Data?
    var path: String?           // relative to the workspace, used for pictures the AI drew
}

/// An attachment waiting in the message box.
struct PendingAttachment: Identifiable {
    let id = UUID()
    var name: String
    var kind: String
    var detail = ""
    var preview = ""
    var thumbnail: Data?
    var context = ""            // the text handed to the model
    var imageBase64: String?    // the picture itself, for a vision model
    var isReading = true
    var failed = false

    var asMessageAttachment: MessageAttachment {
        MessageAttachment(name: name, kind: kind, detail: detail, preview: preview, thumbnail: thumbnail, path: nil)
    }
}

// MARK: summaries of a page or a topic

/// A new memory that looks like an older one. The person chooses to replace the old one or keep both.
struct MemoryConflict: Identifiable {
    let id = UUID()
    let newID: UUID
    let oldID: UUID
    let oldText: String
}
