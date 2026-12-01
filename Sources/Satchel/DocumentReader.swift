// Satchel · DocumentReader.swift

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
import UniformTypeIdentifiers

/// Removes emoji so the assistant's replies stay plain, whatever the model tries to do.
enum EmojiFilter {
    private static func isEmojiScalar(_ scalar: Unicode.Scalar) -> Bool {
        let value = scalar.value
        if value == 0xFE0F || value == 0x20E3 { return true }
        let properties = scalar.properties
        if properties.isEmojiPresentation { return true }
        if properties.isEmoji && value >= 0x2600 { return true }
        return false
    }

    static func strip(_ text: String) -> String {
        var output = String.UnicodeScalarView()
        var removedLast = false
        var skipSpace = false
        for scalar in text.unicodeScalars {
            if scalar.value == 0x200D && removedLast { continue }
            if isEmojiScalar(scalar) {
                removedLast = true
                skipSpace = true
                continue
            }
            removedLast = false
            if skipSpace && scalar == " " {
                skipSpace = false
                if let last = output.last, last != " ", last != "\n" { output.append(scalar) }
                continue
            }
            skipSpace = false
            output.append(scalar)
        }
        return String(output)
    }
}

/// Reads text out of documents and images, entirely on this Mac.
enum DocumentReader {
    struct Result {
        var text: String
        var note: String
    }

    static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "heif", "tif", "tiff", "gif", "bmp", "webp"]

    static func isImage(_ url: URL) -> Bool {
        imageExtensions.contains(url.pathExtension.lowercased())
    }

    private static func readString(_ url: URL) -> String? {
        if let text = try? String(contentsOf: url, encoding: .utf8) { return text }
        if let text = try? String(contentsOf: url, encoding: .isoLatin1) { return text }
        return nil
    }

    static func readText(from url: URL, limit: Int = 20000) -> Result {
        let ext = url.pathExtension.lowercased()
        var body = ""
        var note = ""
        switch ext {
        case "pdf":
            if let document = PDFDocument(url: url) {
                let direct = (document.string ?? "").trimmedText
                if direct.count > 20 {
                    body = direct
                } else {
                    var pieces: [String] = []
                    let pages = min(document.pageCount, 4)
                    for index in 0..<pages {
                        guard let page = document.page(at: index) else { continue }
                        let image = page.thumbnail(of: CGSize(width: 1300, height: 1800), for: .mediaBox)
                        if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                            pieces.append(recogniseText(in: cgImage))
                        }
                    }
                    body = pieces.joined(separator: "\n\n")
                    note = "This PDF has no text layer, so its first \(pages) page(s) were read with on-device OCR."
                }
            } else {
                note = "That PDF could not be opened."
            }
        case "rtf", "rtfd", "doc", "docx", "odt":
            if let attributed = try? NSAttributedString(url: url, options: [:], documentAttributes: nil) {
                body = attributed.string
            } else {
                note = "That document could not be read."
            }
        case "html", "htm":
            if let raw = readString(url) { body = WebSearch.htmlToText(raw) }
        case "xlsx", "xls", "pptx", "ppt", "pages", "numbers", "key":
            note = "This type of file cannot be read yet, so only its name was supplied."
        default:
            if let raw = readString(url) {
                body = raw
            } else {
                note = "This is not a plain text file, so only its name was supplied."
            }
        }
        body = body.trimmedText
        if body.count > limit {
            body = String(body.prefix(limit))
            note += (note.isEmpty ? "" : " ") + "Only the first \(limit) characters were included."
        }
        return Result(text: body, note: note)
    }

    static func recogniseText(in image: CGImage) -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do { try handler.perform([request]) } catch { return "" }
        let observations = request.results ?? []
        return observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }

    /// Where a piece of text is on a picture. x and y are the middle, from 0 to 1, with y counted from the top.
    struct TextBox {
        let text: String
        let x: Double
        let y: Double
    }

    /// Every line of text on a picture with its position, in reading order.
    static func recogniseLines(in image: CGImage) -> [TextBox] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do { try handler.perform([request]) } catch { return [] }
        var boxes: [TextBox] = []
        for observation in request.results ?? [] {
            guard let candidate = observation.topCandidates(1).first else { continue }
            let rect = observation.boundingBox
            boxes.append(TextBox(text: candidate.string, x: Double(rect.midX), y: Double(1 - rect.midY)))
        }
        return boxes.sorted { abs($0.y - $1.y) > 0.008 ? $0.y < $1.y : $0.x < $1.x }
    }

    /// Finds the words in a picture and returns the middle of just those words, not the whole line they are in.
    static func findText(_ query: String, in image: CGImage) -> [TextBox] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do { try handler.perform([request]) } catch { return [] }
        var boxes: [TextBox] = []
        for observation in request.results ?? [] {
            guard let candidate = observation.topCandidates(1).first else { continue }
            let line = candidate.string
            var searchFrom = line.startIndex
            while searchFrom < line.endIndex,
                  let range = line.range(of: query, options: [.caseInsensitive, .diacriticInsensitive], range: searchFrom..<line.endIndex) {
                var rect = observation.boundingBox
                if let part = try? candidate.boundingBox(for: range) { rect = part.boundingBox }
                boxes.append(TextBox(text: line, x: Double(rect.midX), y: Double(1 - rect.midY)))
                searchFrom = range.upperBound
            }
        }
        return boxes.sorted { abs($0.y - $1.y) > 0.008 ? $0.y < $1.y : $0.x < $1.x }
    }

    /// A reduced JPEG for a vision model, plus any text found in the picture.
    /// A reduced JPEG for a vision model, a small thumbnail for the chat, and (only when asked) text found in the picture.
    /// 1024 pixels is plenty for a screenshot and keeps the vision model fast: larger pictures use far more of its memory.
    static func prepareImage(_ url: URL, maxPixels: Int = 1024, needOCR: Bool = true) -> (base64: String, ocr: String, thumbnail: Data?)? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        func scaled(_ size: Int) -> CGImage? {
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: size
            ]
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        }
        guard let cgImage = scaled(maxPixels) else { return nil }
        let bitmap = NSBitmapImageRep(cgImage: cgImage)
        guard let jpeg = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else { return nil }
        var thumbnail: Data?
        if let small = scaled(240) {
            thumbnail = NSBitmapImageRep(cgImage: small).representation(using: .jpeg, properties: [.compressionFactor: 0.7])
        }
        var found = ""
        if needOCR { found = recogniseText(in: scaled(2048) ?? cgImage) }
        return (jpeg.base64EncodedString(), found, thumbnail)
    }

    /// A small picture of the first page of a PDF, for the attachment card.
    static func fileThumbnail(_ url: URL) -> Data? {
        guard url.pathExtension.lowercased() == "pdf", let document = PDFDocument(url: url), let page = document.page(at: 0) else { return nil }
        let image = page.thumbnail(of: CGSize(width: 96, height: 124), for: .mediaBox)
        guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff) else { return nil }
        return bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.7])
    }
}
