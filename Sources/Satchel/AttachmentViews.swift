// Satchel · AttachmentViews.swift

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

/// An attachment sitting above the message box, before it is sent.
struct PendingAttachmentCard: View {
    let item: PendingAttachment
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 9) {
            thumb
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name).font(.system(size: 11, weight: .semibold)).foregroundStyle(Brand.text).lineLimit(1)
                Text(item.isReading ? "Reading…" : item.detail)
                    .font(.system(size: 10))
                    .foregroundStyle(item.failed ? Color.orange : Brand.muted)
                    .lineLimit(1)
                if !item.preview.isEmpty && item.kind != "image" && !item.isReading {
                    Text(item.preview).font(.system(size: 9)).foregroundStyle(Brand.muted).lineLimit(2)
                }
            }
            .frame(maxWidth: 200, alignment: .leading)
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill").font(.system(size: 14)).foregroundStyle(Brand.muted)
            }
            .buttonStyle(.plain)
            .help("Remove this attachment").accessibilityLabel("Remove this attachment")
        }
        .padding(8)
        .background(Brand.surface.opacity(0.95), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Brand.gold.opacity(0.3)))
    }

    @ViewBuilder
    private var thumb: some View {
        if item.isReading {
            ProgressView().controlSize(.small).frame(width: 42, height: 42)
        } else if let data = item.thumbnail, let image = NSImage(data: data) {
            Image(nsImage: image).resizable().scaledToFill().frame(width: 42, height: 42).clipShape(RoundedRectangle(cornerRadius: 7))
        } else {
            Image(systemName: item.kind == "text" ? "text.alignleft" : "doc.text")
                .font(.system(size: 22)).foregroundStyle(Brand.accent).frame(width: 42, height: 42)
        }
    }
}

/// The attachments of a message that was already sent, shown above its text.
struct SentAttachmentsView: View {
    @EnvironmentObject var app: AppModel
    let attachments: [MessageAttachment]
    @State private var expanded: Set<UUID> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(attachments) { item in
                row(item)
            }
        }
    }

    @ViewBuilder
    private func row(_ item: MessageAttachment) -> some View {
        if item.kind == "generated", let path = item.path {
            VStack(alignment: .leading, spacing: 6) {
                if let image = ImageCache.image(for: app.workspaceFileURL(path)) {
                    Image(nsImage: image).resizable().scaledToFit().frame(maxWidth: 440).clipShape(RoundedRectangle(cornerRadius: 10))
                } else {
                    Label("The picture file is no longer there.", systemImage: "photo").font(.system(size: 11)).foregroundStyle(Brand.muted)
                }
                HStack(spacing: 10) {
                    Text(item.detail).font(.system(size: 10)).foregroundStyle(Brand.muted)
                    Button("Open") { NSWorkspace.shared.open(app.workspaceFileURL(path)) }.buttonStyle(.plain).font(.system(size: 10, weight: .semibold)).foregroundStyle(Brand.accent)
                    Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([app.workspaceFileURL(path)]) }.buttonStyle(.plain).font(.system(size: 10, weight: .semibold)).foregroundStyle(Brand.accent)
                }
            }
        } else if item.kind == "image", let data = item.thumbnail, let image = NSImage(data: data) {
            VStack(alignment: .leading, spacing: 4) {
                Image(nsImage: image).resizable().scaledToFit().frame(maxWidth: 220, maxHeight: 220).clipShape(RoundedRectangle(cornerRadius: 9))
                Text(item.name).font(.system(size: 10)).foregroundStyle(Brand.muted).lineLimit(1)
            }
        } else {
            let isOpen = expanded.contains(item.id)
            Button {
                if isOpen { expanded.remove(item.id) } else { expanded.insert(item.id) }
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    if let data = item.thumbnail, let image = NSImage(data: data) {
                        Image(nsImage: image).resizable().scaledToFill().frame(width: 38, height: 48).clipShape(RoundedRectangle(cornerRadius: 5))
                    } else {
                        Image(systemName: item.kind == "text" ? "text.alignleft" : "doc.text").font(.system(size: 20)).foregroundStyle(Brand.accent).frame(width: 30)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.name).font(.system(size: 11, weight: .semibold)).foregroundStyle(Brand.text).lineLimit(1)
                        if !item.detail.isEmpty { Text(item.detail).font(.system(size: 10)).foregroundStyle(Brand.muted) }
                        if !item.preview.isEmpty {
                            Text(item.preview).font(.system(size: 10)).foregroundStyle(Brand.muted).lineLimit(isOpen ? 14 : 2).multilineTextAlignment(.leading)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down").font(.system(size: 9)).foregroundStyle(Brand.muted)
                }
                .padding(9)
                .frame(maxWidth: 420, alignment: .leading)
                .background(Brand.surface.opacity(0.9), in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(Brand.gold.opacity(0.25)))
            }
            .buttonStyle(.plain)
        }
    }
}

/// A slim line in the chat showing something the AI did on this Mac.
struct ActionRow: View {
    let message: ChatMessage

    private var icon: String {
        if message.content.hasPrefix("Denied") { return "hand.raised.fill" }
        if message.content.hasPrefix("Blocked") { return "nosign" }
        return "gearshape.fill"
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 10)).foregroundStyle(Brand.accent)
            Text(message.content).font(.system(size: 11)).foregroundStyle(Brand.muted).lineLimit(3).textSelection(.enabled)
            Spacer()
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 2)
    }
}
