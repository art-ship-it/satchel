// Satchel · CodePanel.swift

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

struct CodePanel: View {

    let source: String

    private var language: String {

        let first = source.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false).first ?? ""

        return first.trimmingCharacters(in: .whitespaces).isEmpty ? "CODE" : String(first).uppercased()

    }

    private var code: String {

        let lines = source.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)

        return lines.count > 1 ? String(lines[1]) : String(lines[0])

    }

    var body: some View {

        VStack(alignment: .leading, spacing: 0) {

            HStack {

                Text(language).font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(Brand.gold)

                Spacer()

                Button {

                    NSPasteboard.general.clearContents()

                    NSPasteboard.general.setString(code, forType: .string)

                } label: {

                    Label("Copy code", systemImage: "doc.on.doc").font(.system(size: 10)).foregroundStyle(.white.opacity(0.8))

                }.buttonStyle(.plain)

            }.padding(10).background(Brand.isDark ? Color(hex: "303641")! : Color(red: 34/255, green: 43/255, blue: 39/255))

            ScrollView(.horizontal) {

                Text(code)

                    .font(.system(size: 11, design: .monospaced))

                    .foregroundStyle(Brand.isDark ? Color(hex: "F2F0EA")! : Color(red: 232/255, green: 236/255, blue: 228/255))

                    .textSelection(.enabled)

                    .frame(maxWidth: .infinity, alignment: .leading)

                    .padding(12)

            }

            .background(Brand.isDark ? Color(hex: "171B22")! : Color(red: 25/255, green: 31/255, blue: 29/255))

        }

        .clipShape(RoundedRectangle(cornerRadius: 9))

    }

}
