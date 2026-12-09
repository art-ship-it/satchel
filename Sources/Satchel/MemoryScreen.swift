// Satchel · MemoryScreen.swift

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

struct MemoryScreen: View {
    @EnvironmentObject var app: AppModel
    @State private var newText = ""
    @State private var newCategory = "General"
    @State private var newImportance = 2
    @State private var filterCategory = "All"

    private var visible: [MemoryItem] {
        app.filteredMemories.filter { filterCategory == "All" || $0.category == filterCategory }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Memory that works for you.")
                .font(.system(size: 24, design: .serif)).foregroundStyle(Brand.ink)
            Text("Everything here is given to Satchel with every message, so it always knows it. Stored in your Satchel folder.")
                .font(.system(size: 12)).foregroundStyle(Brand.muted)

            HStack(spacing: 8) {
                TextField("Add something for Satchel to remember…", text: $newText)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { addNew() }
                Picker("", selection: $newCategory) {
                    ForEach(MemoryCategory.all, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }.labelsHidden().frame(width: 120)
                Picker("", selection: $newImportance) {
                    Text("Low").tag(1)
                    Text("Normal").tag(2)
                    Text("High").tag(3)
                }.labelsHidden().frame(width: 90)
                Button("Add") { addNew() }
                    .buttonStyle(.borderedProminent).tint(Brand.accent)
                    .disabled(newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            HStack(spacing: 8) {
                TextField("Search memories", text: $app.memorySearch)
                    .textFieldStyle(.roundedBorder)
                Picker("", selection: $filterCategory) {
                    Text("All categories").tag("All")
                    ForEach(MemoryCategory.all, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }.labelsHidden().frame(width: 150)
                Text("\(visible.count) of \(app.memories.count)")
                    .font(.system(size: 10)).foregroundStyle(Brand.muted)
            }

            if visible.isEmpty {
                Text(app.memories.isEmpty ? "Nothing saved yet. Add a memory above, or just tell Satchel \"remember that …\" in a chat." : "No memories match.")
                    .font(.system(size: 12)).foregroundStyle(Brand.muted)
                    .padding(.top, 8)
            }

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(visible) { item in
                        MemoryRow(item: item)
                    }
                }
            }

            Text("Stored in your Satchel folder · High-importance memories are repeated to the AI on every message.")
                .font(.system(size: 10)).foregroundStyle(Brand.muted)
        }.padding(28)
    }

    private func addNew() {
        if app.addMemory(newText, category: newCategory, importance: newImportance) { newText = "" }
    }
}

struct MemoryRow: View {
    @EnvironmentObject var app: AppModel
    let item: MemoryItem
    @State private var editing = false
    @State private var draft = ""
    @State private var draftCategory = "General"
    @State private var draftImportance = 2

    var body: some View {
        let level = min(3, max(1, item.importance))
        VStack(alignment: .leading, spacing: 8) {
            if editing {
                TextField("Memory", text: $draft, axis: .vertical)
                    .textFieldStyle(.roundedBorder).lineLimit(1...4)
                HStack(spacing: 8) {
                    Picker("", selection: $draftCategory) {
                        ForEach(MemoryCategory.all, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }.labelsHidden().frame(width: 120)
                    Picker("", selection: $draftImportance) {
                        Text("Low").tag(1)
                        Text("Normal").tag(2)
                        Text("High").tag(3)
                    }.labelsHidden().frame(width: 90)
                    Spacer()
                    Button("Cancel") { editing = false }
                        .buttonStyle(.bordered).controlSize(.small)
                    Button("Save") {
                        app.updateMemory(id: item.id, text: draft, category: draftCategory, importance: draftImportance)
                        editing = false
                    }.buttonStyle(.borderedProminent).tint(Brand.accent).controlSize(.small)
                }
            } else {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.text)
                            .font(.system(size: 13)).foregroundStyle(Brand.text)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        HStack(spacing: 8) {
                            Text(item.category.uppercased())
                                .font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(Brand.accent)
                            Text(String(repeating: "★", count: level) + String(repeating: "☆", count: 3 - level))
                                .font(.system(size: 10)).foregroundStyle(Brand.muted)
                        }
                    }
                    Button {
                        draft = item.text
                        draftCategory = item.category
                        draftImportance = item.importance
                        editing = true
                    } label: {
                        Image(systemName: "pencil")
                    }.buttonStyle(.plain).foregroundStyle(Brand.muted).help("Edit").accessibilityLabel("Edit this memory")
                    Button { app.deleteMemory(id: item.id) } label: {
                        Image(systemName: "trash")
                    }.buttonStyle(.plain).foregroundStyle(Brand.muted).help("Delete").accessibilityLabel("Delete this memory")
                }
            }
        }
        .padding(12)
        .background(Brand.surface, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Brand.border.opacity(0.8)))
    }
}
