// Satchel · Connections.swift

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

/// Connections: optional, built-in links to GitHub and to Google Docs, Sheets and Slides.
/// Both are off until the person switches them on in Settings. There is no plugin system and no downloaded code:
/// every connection is part of Satchel itself, so there is nothing that can read chats or memory behind your back.
enum Connections {
    static let githubReadNames: Set<String> = ["github_search", "github_list", "github_read", "github_issue"]
    static let githubWriteNames: Set<String> = ["github_create_issue", "github_comment"]
    static let googleNames: Set<String> = ["google_read"]

    static var readOnlyNames: Set<String> { githubReadNames.union(googleNames) }
    static var alwaysAskNames: Set<String> { githubWriteNames }
    static var allNames: Set<String> { readOnlyNames.union(githubWriteNames) }
    static func handles(_ name: String) -> Bool { allNames.contains(name) }

    // MARK: what the model is told it can do

    private static func tool(_ name: String, _ description: String, _ props: [(String, String, String)] = [], required: [String] = []) -> [String: Any] {
        var properties: [String: Any] = [:]
        for (key, type, text) in props { properties[key] = ["type": type, "description": text] as [String: Any] }
        let parameters: [String: Any] = ["type": "object", "properties": properties, "required": required]
        let function: [String: Any] = ["name": name, "description": description, "parameters": parameters]
        return ["type": "function", "function": function]
    }

    /// Only the tools that are switched on are offered, so a small model is not distracted by tools it cannot use.
    static func schemas(github: Bool, google: Bool, canWrite: Bool) -> [[String: Any]] {
        var list: [[String: Any]] = []
        if github {
            list.append(tool("github_search", "Search GitHub for repositories, issues and pull requests, or code.",
                             [("query", "string", "The search words"),
                              ("kind", "string", "repositories, issues or code. Default repositories. Code search needs the user's token")],
                             required: ["query"]))
            list.append(tool("github_list", "List open issues or pull requests in a GitHub repository, or the user's own repositories when no repo is given.",
                             [("repo", "string", "owner/name, for example art-ship-it/satchel. Leave empty for the user's own repositories"),
                              ("kind", "string", "issues or pulls. Default issues"),
                              ("state", "string", "open, closed or all. Default open")]))
            list.append(tool("github_read", "Read a file from a GitHub repository, or list a folder in it. Leave the path empty to list the top folder.",
                             [("repo", "string", "owner/name"),
                              ("path", "string", "File or folder path inside the repository"),
                              ("ref", "string", "Optional branch, tag or commit")],
                             required: ["repo"]))
            list.append(tool("github_issue", "Read one issue or pull request with its first comments.",
                             [("repo", "string", "owner/name"), ("number", "integer", "The issue or pull request number")],
                             required: ["repo", "number"]))
            if canWrite {
                list.append(tool("github_create_issue", "Create a new issue in a GitHub repository. The user is always asked first.",
                                 [("repo", "string", "owner/name"), ("title", "string", "Issue title"), ("body", "string", "Issue text")],
                                 required: ["repo", "title"]))
                list.append(tool("github_comment", "Add a comment to an issue or pull request. The user is always asked first.",
                                 [("repo", "string", "owner/name"), ("number", "integer", "Issue or pull request number"), ("body", "string", "Comment text")],
                                 required: ["repo", "number", "body"]))
            }
        }
        if google {
            list.append(tool("google_read", "Read the text of a Google Doc, Google Sheet or Google Slides file that is shared by link, from its web address. A path to a .gdoc, .gsheet or .gslides file in the user's synced Google Drive folder also works.",
                             [("link", "string", "The docs.google.com address, or the path of a .gdoc, .gsheet or .gslides file")],
                             required: ["link"]))
        }
        return list
    }

    // MARK: describing an action to the user

    private static func text(_ value: Any?) -> String {
        if let string = value as? String { return string }
        if let number = value as? NSNumber { return number.stringValue }
        return ""
    }

    static func describe(_ name: String, _ args: [String: Any]) -> String {
        func s(_ key: String) -> String { text(args[key]) }
        switch name {
        case "github_search": return "Searching GitHub for “\(s("query"))”"
        case "github_list": return s("repo").isEmpty ? "Listing your GitHub repositories" : "Listing \(s("kind").isEmpty ? "issues" : s("kind")) in \(s("repo"))"
        case "github_read": return "Reading \(s("path").isEmpty ? "the top folder" : s("path")) in \(s("repo")) on GitHub"
        case "github_issue": return "Reading #\(s("number")) in \(s("repo")) on GitHub"
        case "github_create_issue": return "Creating the GitHub issue “\(s("title"))” in \(s("repo"))"
        case "github_comment": return "Commenting on #\(s("number")) in \(s("repo")) on GitHub"
        case "google_read": return "Reading the Google file \(s("link"))"
        default: return "Using \(name)"
        }
    }

    /// The full detail shown in the approval window.
    static func detail(_ name: String, _ args: [String: Any]) -> String {
        func s(_ key: String) -> String { text(args[key]) }
        switch name {
        case "github_create_issue": return "Repository: \(s("repo"))\nTitle: \(s("title"))\n\n\(s("body"))"
        case "github_comment": return "Repository: \(s("repo"))\nIssue or pull request: #\(s("number"))\n\n\(s("body"))"
        default: return describe(name, args)
        }
    }

    static func warnings(_ name: String, _ args: [String: Any]) -> [String] {
        githubWriteNames.contains(name)
            ? ["Posts to GitHub under your account. On a public repository everyone can see it, and you cannot unpost it from here."]
            : []
    }

    // MARK: reading addresses

    /// "owner/name" from the same, or from a github.com address.
    static func normalizeRepo(_ input: String) -> String? {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["https://github.com/", "http://github.com/", "https://www.github.com/", "github.com/"] where text.lowercased().hasPrefix(prefix) {
            text = String(text.dropFirst(prefix.count))
            break
        }
        let parts = text.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
        guard parts.count >= 2 else { return nil }
        var name = parts[1]
        if name.hasSuffix(".git") { name = String(name.dropLast(4)) }
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-")
        func clean(_ part: String) -> Bool { !part.isEmpty && part.unicodeScalars.allSatisfy { allowed.contains($0) } && part != "." && part != ".." }
        guard clean(parts[0]), clean(name) else { return nil }
        return parts[0] + "/" + name
    }

    enum GoogleKind: String { case doc, sheet, slides }

    struct GoogleTarget: Equatable {
        var kind: GoogleKind
        var id: String
        var gid: String?
    }

    static func googleTarget(from link: String) -> GoogleTarget? {
        let text = link.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: text), let host = url.host?.lowercased(), host == "docs.google.com" else { return nil }
        let parts = url.path.split(separator: "/").map(String.init)
        guard let dIndex = parts.firstIndex(of: "d"), dIndex >= 1, dIndex + 1 < parts.count else { return nil }
        let kind: GoogleKind
        switch parts[dIndex - 1] {
        case "document": kind = .doc
        case "spreadsheets": kind = .sheet
        case "presentation": kind = .slides
        default: return nil
        }
        let id = parts[dIndex + 1]
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-")
        guard id.count >= 10, id.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        var gid: String? = nil
        if let fragment = url.fragment, fragment.hasPrefix("gid="), fragment.count > 4, fragment.dropFirst(4).allSatisfy({ $0.isNumber }) { gid = String(fragment.dropFirst(4)) }
        if gid == nil, let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
           let value = items.first(where: { $0.name == "gid" })?.value, !value.isEmpty, value.allSatisfy({ $0.isNumber }) { gid = value }
        return GoogleTarget(kind: kind, id: id, gid: gid)
    }

    /// Google Drive for desktop keeps small pointer files (.gdoc, .gsheet, .gslides) that hold the web address.
    static func googleTarget(fromPointerFile data: Data, fileExtension: String) -> GoogleTarget? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let link = object["url"] as? String, let target = googleTarget(from: link) { return target }
        guard let id = object["doc_id"] as? String, !id.isEmpty else { return nil }
        let kind: GoogleKind
        switch fileExtension.lowercased() {
        case "gdoc": kind = .doc
        case "gsheet": kind = .sheet
        case "gslides": kind = .slides
        default: return nil
        }
        return googleTarget(from: "https://docs.google.com/\(kind == .doc ? "document" : (kind == .sheet ? "spreadsheets" : "presentation"))/d/\(id)/edit")
    }

    static func googleExportURL(_ target: GoogleTarget) -> URL? {
        switch target.kind {
        case .doc: return URL(string: "https://docs.google.com/document/d/\(target.id)/export?format=txt")
        case .slides: return URL(string: "https://docs.google.com/presentation/d/\(target.id)/export?format=txt")
        case .sheet:
            var text = "https://docs.google.com/spreadsheets/d/\(target.id)/export?format=csv"
            if let gid = target.gid { text += "&gid=\(gid)" }
            return URL(string: text)
        }
    }

    // MARK: doing it

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 40
        return URLSession(configuration: configuration)
    }()

    struct APIResult {
        var status: Int
        var json: Any?
        var error: String?
    }

    static func githubRequest(_ method: String, _ path: String, query: [URLQueryItem] = [], body: [String: Any]? = nil, token: String) async -> APIResult {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.github.com"
        components.path = path
        if !query.isEmpty { components.queryItems = query }
        guard let url = components.url else { return APIResult(status: 0, json: nil, error: "That address is not valid.") }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("Satchel", forHTTPHeaderField: "User-Agent")
        let cleanToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanToken.isEmpty { request.setValue("Bearer " + cleanToken, forHTTPHeaderField: "Authorization") }
        if let body = body {
            request.httpBody = try? JSONSerialization.data(withJSONObject: body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        do {
            let (data, response) = try await session.data(for: request)
            let http = response as? HTTPURLResponse
            let status = http?.statusCode ?? 0
            let json = try? JSONSerialization.jsonObject(with: data)
            if (200..<300).contains(status) { return APIResult(status: status, json: json, error: nil) }
            let remaining = http?.value(forHTTPHeaderField: "x-ratelimit-remaining") ?? ""
            return APIResult(status: status, json: json, error: failureText(status: status, rateLimited: remaining == "0", hasToken: !cleanToken.isEmpty,
                                                                              message: (json as? [String: Any])?["message"] as? String))
        } catch {
            return APIResult(status: 0, json: nil, error: "Could not reach GitHub: \(error.localizedDescription)")
        }
    }

    static func failureText(status: Int, rateLimited: Bool, hasToken: Bool, message: String?) -> String {
        switch status {
        case 401: return "GitHub did not accept the token. Check it in Settings > Connections."
        case 403 where rateLimited: return hasToken ? "GitHub says too many requests were made. Try again later." : "GitHub limits requests without a token. Add one in Settings > Connections, or try again later."
        case 403: return "GitHub refused this" + (message.map { ": " + $0 } ?? ".") + (hasToken ? " The token may not have permission for it." : " It may need a token.")
        case 404: return hasToken ? "Not found. The name may be wrong, or the token may not have access to it." : "Not found. If it is a private repository, add a token in Settings > Connections."
        case 422: return "GitHub could not use that: " + (message ?? "invalid input") + "."
        default: return "GitHub answered with an error (\(status))" + (message.map { ": " + $0 } ?? ".")
        }
    }

    private static func clipText(_ text: String, _ limit: Int) -> String {
        let flat = text.replacingOccurrences(of: "\r\n", with: "\n")
        return flat.count > limit ? String(flat.prefix(limit)) + "\n[shortened]" : flat
    }

    private static func line(_ item: [String: Any]) -> String {
        let number = (item["number"] as? Int).map { "#\($0) " } ?? ""
        let title = (item["title"] as? String) ?? ""
        let user = ((item["user"] as? [String: Any])?["login"] as? String) ?? ""
        let state = (item["state"] as? String) ?? ""
        let date = String(((item["updated_at"] as? String) ?? "").prefix(10))
        return "\(number)\(title) [\(state)] by \(user), updated \(date)"
    }

    static func run(_ name: String, args: [String: Any], token: String) async -> String {
        func s(_ key: String) -> String { text(args[key]).trimmingCharacters(in: .whitespacesAndNewlines) }
        if name == "google_read" { return await googleRead(s("link")) }

        func repo() -> String? { normalizeRepo(s("repo")) }
        let badRepo = "ERROR: the repository must be written as owner/name, for example art-ship-it/satchel."
        switch name {
        case "github_search":
            let query = s("query")
            if query.isEmpty { return "ERROR: give some search words." }
            let kind = s("kind").lowercased()
            let endpoint = kind == "issues" ? "issues" : (kind == "code" ? "code" : "repositories")
            let result = await githubRequest("GET", "/search/\(endpoint)", query: [URLQueryItem(name: "q", value: query), URLQueryItem(name: "per_page", value: "8")], token: token)
            if let error = result.error { return "ERROR: " + error }
            let items = ((result.json as? [String: Any])?["items"] as? [[String: Any]]) ?? []
            if items.isEmpty { return "Nothing found." }
            return items.map { item -> String in
                if endpoint == "repositories" {
                    return "\((item["full_name"] as? String) ?? ""): \((item["description"] as? String) ?? "no description") (\((item["stargazers_count"] as? Int) ?? 0) stars)"
                }
                if endpoint == "code" {
                    let r = ((item["repository"] as? [String: Any])?["full_name"] as? String) ?? ""
                    return "\(r): \((item["path"] as? String) ?? "")"
                }
                let r = ((item["repository_url"] as? String) ?? "").replacingOccurrences(of: "https://api.github.com/repos/", with: "")
                return r + " " + line(item)
            }.joined(separator: "\n")

        case "github_list":
            let rawRepo = s("repo")
            if rawRepo.isEmpty {
                if token.trimmingCharacters(in: .whitespaces).isEmpty { return "ERROR: listing your own repositories needs a token. Add one in Settings > Connections, or give a repository." }
                let result = await githubRequest("GET", "/user/repos", query: [URLQueryItem(name: "sort", value: "updated"), URLQueryItem(name: "per_page", value: "20")], token: token)
                if let error = result.error { return "ERROR: " + error }
                let items = (result.json as? [[String: Any]]) ?? []
                if items.isEmpty { return "No repositories found." }
                return items.map { "\(($0["full_name"] as? String) ?? "") \(($0["private"] as? Bool) == true ? "(private)" : "(public)"): \(($0["description"] as? String) ?? "no description")" }.joined(separator: "\n")
            }
            guard let r = normalizeRepo(rawRepo) else { return badRepo }
            let wantsPulls = s("kind").lowercased().hasPrefix("pull")
            let state = ["open", "closed", "all"].contains(s("state").lowercased()) ? s("state").lowercased() : "open"
            let result = await githubRequest("GET", "/repos/\(r)/\(wantsPulls ? "pulls" : "issues")",
                                             query: [URLQueryItem(name: "state", value: state), URLQueryItem(name: "per_page", value: "20")], token: token)
            if let error = result.error { return "ERROR: " + error }
            var items = (result.json as? [[String: Any]]) ?? []
            if !wantsPulls { items = items.filter { $0["pull_request"] == nil } }
            if items.isEmpty { return "No \(state) \(wantsPulls ? "pull requests" : "issues") found in \(r)." }
            return items.map { line($0) }.joined(separator: "\n")

        case "github_read":
            guard let r = repo() else { return badRepo }
            var path = s("path")
            while path.hasPrefix("/") { path.removeFirst() }
            if path.contains("..") { return "ERROR: that path is not allowed." }
            var query: [URLQueryItem] = []
            if !s("ref").isEmpty { query.append(URLQueryItem(name: "ref", value: s("ref"))) }
            let result = await githubRequest("GET", "/repos/\(r)/contents" + (path.isEmpty ? "" : "/" + path), query: query, token: token)
            if let error = result.error { return "ERROR: " + error }
            if let list = result.json as? [[String: Any]] {
                return list.map { "\(($0["type"] as? String) == "dir" ? "folder" : "file")  \(($0["path"] as? String) ?? "")" }.joined(separator: "\n")
            }
            guard let file = result.json as? [String: Any], (file["type"] as? String) == "file" else { return "ERROR: that is not a file or folder GitHub can show." }
            if ((file["size"] as? Int) ?? 0) > 400_000 { return "ERROR: that file is too large to read here." }
            guard let encoded = file["content"] as? String,
                  let data = Data(base64Encoded: encoded.replacingOccurrences(of: "\n", with: "")),
                  let content = String(data: data, encoding: .utf8) else { return "ERROR: that file is not plain text." }
            return content

        case "github_issue":
            guard let r = repo() else { return badRepo }
            guard let number = Int(s("number")), number > 0 else { return "ERROR: give the issue or pull request number." }
            let issue = await githubRequest("GET", "/repos/\(r)/issues/\(number)", token: token)
            if let error = issue.error { return "ERROR: " + error }
            guard let item = issue.json as? [String: Any] else { return "ERROR: GitHub sent something unexpected." }
            var out = (item["pull_request"] != nil ? "Pull request " : "Issue ") + line(item) + "\n\n" + clipText((item["body"] as? String) ?? "(no description)", 3500)
            let comments = await githubRequest("GET", "/repos/\(r)/issues/\(number)/comments", query: [URLQueryItem(name: "per_page", value: "8")], token: token)
            if let list = comments.json as? [[String: Any]], !list.isEmpty {
                out += "\n\nComments:"
                for comment in list {
                    let who = ((comment["user"] as? [String: Any])?["login"] as? String) ?? ""
                    out += "\n- \(who): " + clipText((comment["body"] as? String) ?? "", 700)
                }
            }
            return out

        case "github_create_issue":
            guard let r = repo() else { return badRepo }
            if token.trimmingCharacters(in: .whitespaces).isEmpty { return "ERROR: creating an issue needs a token. Add one in Settings > Connections." }
            if s("title").isEmpty { return "ERROR: an issue needs a title." }
            let result = await githubRequest("POST", "/repos/\(r)/issues", body: ["title": s("title"), "body": text(args["body"])], token: token)
            if let error = result.error { return "ERROR: " + error }
            let created = result.json as? [String: Any]
            return "Created issue #\((created?["number"] as? Int) ?? 0): \((created?["html_url"] as? String) ?? "")"

        case "github_comment":
            guard let r = repo() else { return badRepo }
            if token.trimmingCharacters(in: .whitespaces).isEmpty { return "ERROR: commenting needs a token. Add one in Settings > Connections." }
            guard let number = Int(s("number")), number > 0 else { return "ERROR: give the issue or pull request number." }
            if s("body").isEmpty { return "ERROR: a comment needs some text." }
            let result = await githubRequest("POST", "/repos/\(r)/issues/\(number)/comments", body: ["body": text(args["body"])], token: token)
            if let error = result.error { return "ERROR: " + error }
            return "Comment added: \(((result.json as? [String: Any])?["html_url"] as? String) ?? "")"

        default: return "ERROR: there is no tool called \(name)."
        }
    }

    static func googleRead(_ link: String) async -> String {
        var target = googleTarget(from: link)
        if target == nil, link.hasPrefix("/") || link.hasPrefix("~") {
            let url = URL(fileURLWithPath: (link as NSString).expandingTildeInPath)
            let ext = url.pathExtension.lowercased()
            guard ["gdoc", "gsheet", "gslides"].contains(ext) else { return "ERROR: that is not a Google Docs, Sheets or Slides file." }
            let size = ((try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? NSNumber)?.intValue ?? 0
            guard size > 0, size < 50_000, let data = try? Data(contentsOf: url) else { return "ERROR: that file could not be read." }
            target = googleTarget(fromPointerFile: data, fileExtension: ext)
        }
        guard let found = target, let url = googleExportURL(found) else {
            return "ERROR: that is not a Google Docs, Sheets or Slides address. It should start with https://docs.google.com/document, /spreadsheets or /presentation."
        }
        var request = URLRequest(url: url)
        request.setValue("Satchel", forHTTPHeaderField: "User-Agent")
        do {
            let (data, response) = try await session.data(for: request)
            let http = response as? HTTPURLResponse
            let type = (http?.value(forHTTPHeaderField: "Content-Type") ?? "").lowercased()
            if let status = http?.statusCode, status == 404 { return "ERROR: Google could not find that file." }
            if (http?.statusCode ?? 0) >= 400 || type.contains("text/html") || (response.url?.host ?? "").contains("accounts.google") {
                return "ERROR: this file is private, so Google would not give it to Satchel. Set its sharing to “Anyone with the link can view”, or download it as a Word, Excel or PowerPoint file into your Satchel folder, which Satchel can read."
            }
            guard var content = String(data: data, encoding: .utf8) else { return "ERROR: the file could not be read as text." }
            if content.hasPrefix("\u{FEFF}") { content.removeFirst() }
            if content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "The file is empty." }
            let note = found.kind == .sheet ? "(Only one sheet is read: " + (found.gid.map { "the tab with gid \($0)" } ?? "the first tab") + ". To read another tab, open it and use that web address.)\n\n" : ""
            return note + content
        } catch {
            return "ERROR: could not reach Google: \(error.localizedDescription)"
        }
    }

    // MARK: the token file

    /// The token lives in one small file inside the Satchel folder, readable only by your Mac account.
    static func writeToken(_ token: String, to url: URL) throws {
        let folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let clean = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if clean.isEmpty {
            if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
            return
        }
        let data = try JSONSerialization.data(withJSONObject: ["githubToken": clean])
        try data.write(to: url, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
    }

    static func readToken(from url: URL) -> String {
        guard let data = try? Data(contentsOf: url),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: String] else { return "" }
        return object["githubToken"] ?? ""
    }
}

/// The "Connections" block in Settings.
struct ConnectionsSettingsBlock: View {
    @EnvironmentObject var app: AppModel
    @State private var tokenText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("These are built into Satchel. Nothing is installed and no one else's code runs. Each one is off until you switch it on, and Actions (above) must be on for Satchel to use them.")
                .font(.system(size: 11)).foregroundStyle(Brand.muted)

            Toggle(isOn: Binding(get: { app.githubEnabled }, set: { app.githubEnabled = $0; app.saveSettings() })) {
                Text("GitHub").font(.system(size: 12, weight: .semibold))
            }.toggleStyle(.switch)
            Text("Read repositories, files, issues and pull requests. Public repositories work without a token. A token lets Satchel see your private repositories and, only after you approve each one, create issues and comments.")
                .font(.system(size: 11)).foregroundStyle(Brand.muted)
            if app.githubEnabled {
                SecureField("GitHub token (optional)", text: $tokenText).textFieldStyle(.roundedBorder).font(.system(size: 12))
                HStack(spacing: 10) {
                    Button("Save token") { app.saveGitHubToken(tokenText); tokenText = "" }
                        .buttonStyle(.bordered).disabled(tokenText.trimmingCharacters(in: .whitespaces).isEmpty)
                    Button("Test connection") { Task { await app.testGitHubConnection() } }.buttonStyle(.bordered)
                    if !app.githubToken.isEmpty {
                        Button("Remove token") { app.saveGitHubToken("") }.buttonStyle(.bordered)
                    }
                }
                Text(app.githubToken.isEmpty ? "No token saved." : "A token is saved in your Satchel folder, in Configuration, readable only by your Mac account. It is never shown again or written to the action log.")
                    .font(.system(size: 11)).foregroundStyle(Brand.muted)
                Text("Make one at github.com/settings/tokens. A fine-grained token limited to the repositories you choose is safest. Give it read access, and add write access to Issues only if you want Satchel to post for you.")
                    .font(.system(size: 11)).foregroundStyle(Brand.muted)
                if !app.connectionsStatus.isEmpty {
                    Text(app.connectionsStatus).font(.system(size: 11)).foregroundStyle(Brand.accent).textSelection(.enabled)
                }
            }

            Divider()

            Toggle(isOn: Binding(get: { app.googleEnabled }, set: { app.googleEnabled = $0; app.saveSettings() })) {
                Text("Google Docs, Sheets and Slides").font(.system(size: 12, weight: .semibold))
            }.toggleStyle(.switch)
            Text("Paste a link, or point Satchel at a file in your synced Google Drive folder, and it reads the text. This works for files shared as “Anyone with the link can view”. Satchel does not sign in to Google, cannot open private files and cannot change your documents. For a private file, download it as Word, Excel or PowerPoint into your Satchel folder instead.")
                .font(.system(size: 11)).foregroundStyle(Brand.muted)
        }
    }
}
