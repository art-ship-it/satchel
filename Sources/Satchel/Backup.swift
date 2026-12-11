// Satchel · Backup.swift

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

/// One-click backup of chats, memory and settings to a folder you choose.
struct BackupSettingsBlock: View {
    @EnvironmentObject var app: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("You have \(app.conversations.count) chat\(app.conversations.count == 1 ? "" : "s") and \(app.memories.count) memor\(app.memories.count == 1 ? "y" : "ies").")
                .font(.system(size: 12)).foregroundStyle(Brand.text)
            Text("Back up copies your chats, memory and settings into a new dated folder wherever you choose, such as an external drive or iCloud Drive. Passwords and keys from Connections are left out on purpose. Models and downloaded pictures are not copied either.")
                .font(.system(size: 11)).foregroundStyle(Brand.muted).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button("Back up now…") { app.backUpData() }
                    .buttonStyle(.borderedProminent).tint(Brand.accent).foregroundStyle(Brand.buttonText)
                if !app.backupStatus.isEmpty {
                    Text(app.backupStatus).font(.system(size: 11)).foregroundStyle(app.backupStatus.hasPrefix("Backed up") ? Brand.accent : Color.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Text("To restore, quit Satchel, then copy the Conversations and Memory folders and Configuration/settings.json from the backup back into your Satchel folder, replacing what is there. Keep a copy of the current folder first.")
                .font(.system(size: 10)).foregroundStyle(Brand.muted).fixedSize(horizontal: false, vertical: true)
        }
    }
}
