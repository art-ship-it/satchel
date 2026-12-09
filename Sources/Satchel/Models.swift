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

    init(title: String) {
        self.title = title
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, updated, messages, notes, summary, summarisedCount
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
