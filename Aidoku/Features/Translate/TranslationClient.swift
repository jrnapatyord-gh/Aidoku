//
//  TranslationClient.swift
//  Aidoku
//
//  Calls the novel-translator server (POST /api/translate).
//

import Foundation

struct TranslationRequest: Encodable, Equatable {
    let sourceId: String
    let mangaKey: String
    let mangaTitle: String
    let chapterKey: String
    let chapterTitle: String
    let text: String
    var force = false

    enum CodingKeys: String, CodingKey {
        case sourceId = "source_id"
        case mangaKey = "manga_key"
        case mangaTitle = "manga_title"
        case chapterKey = "chapter_key"
        case chapterTitle = "chapter_title"
        case text, force
    }
}

enum TranslationError: LocalizedError, Equatable {
    case notConfigured
    case server(String)
    case network(String)

    var errorDescription: String? {
        switch self {
            case .notConfigured: "ยังไม่ได้ตั้งค่า URL/Token ของเซิร์ฟเวอร์แปล (ตั้งค่า > ขั้นสูง)"
            case .server(let detail): detail
            case .network(let message): "เชื่อมต่อเซิร์ฟเวอร์แปลไม่ได้: \(message)"
        }
    }
}

struct TranslationClient {
    static let serverKey = "Translate.serverURL"
    static let tokenKey = "Translate.token"

    var baseURL: URL?
    var token: String
    var session: URLSession = .shared

    static func fromSettings(_ defaults: UserDefaults = .standard) -> TranslationClient {
        let server = defaults.string(forKey: serverKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let token = defaults.string(forKey: tokenKey)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return TranslationClient(baseURL: URL(string: server), token: token)
    }

    func translate(_ request: TranslationRequest) async throws -> String {
        guard let baseURL, baseURL.scheme != nil, !token.isEmpty else {
            throw TranslationError.notConfigured
        }
        var urlRequest = URLRequest(url: baseURL.appendingPathComponent("api/translate"))
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = 300 // server translates the whole chapter synchronously
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        urlRequest.httpBody = try JSONEncoder().encode(request)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            throw TranslationError.network(error.localizedDescription)
        }

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 200, let body = try? JSONDecoder().decode(OkBody.self, from: data) {
            return body.text
        }
        if let body = try? JSONDecoder().decode(ErrorBody.self, from: data) {
            throw TranslationError.server(body.detail)
        }
        throw TranslationError.server("เซิร์ฟเวอร์แปลตอบกลับผิดรูปแบบ (HTTP \(status))")
    }

    private struct OkBody: Decodable { let text: String }
    private struct ErrorBody: Decodable { let detail: String }
}
