//
//  TranslationClientTests.swift
//  Aidoku
//

@testable import Aidoku
import Foundation
import Testing

final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var handler: ((URLRequest) throws -> (Int, Data))?
    nonisolated(unsafe) static var lastRequest: URLRequest?
    nonisolated(unsafe) static var lastBody: Data?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        Self.lastRequest = request
        Self.lastBody = request.httpBody ?? request.httpBodyStream.map { stream in
            stream.open()
            defer { stream.close() }
            var data = Data()
            var buffer = [UInt8](repeating: 0, count: 4096)
            while stream.hasBytesAvailable {
                let count = stream.read(&buffer, maxLength: buffer.count)
                if count <= 0 { break }
                data.append(buffer, count: count)
            }
            return data
        }
        do {
            let (status, data) = try Self.handler!(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
}

@Suite(.serialized)
struct TranslationClientTests {
    let request = TranslationRequest(
        sourceId: "src", mangaKey: "m1", mangaTitle: "Novel",
        chapterKey: "c1", chapterTitle: "Ch 1", text: "Hello"
    )

    func client(token: String = "tok") -> TranslationClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return TranslationClient(
            baseURL: URL(string: "http://127.0.0.1:8095"),
            token: token,
            session: URLSession(configuration: config)
        )
    }

    @Test func successSendsContractAndReturnsText() async throws {
        StubURLProtocol.handler = { _ in (200, Data(#"{"text":"สวัสดี","cached":false}"#.utf8)) }
        let text = try await client().translate(request)
        #expect(text == "สวัสดี")
        let sent = try #require(StubURLProtocol.lastRequest)
        #expect(sent.url?.absoluteString == "http://127.0.0.1:8095/api/translate")
        #expect(sent.httpMethod == "POST")
        #expect(sent.value(forHTTPHeaderField: "Authorization") == "Bearer tok")
        let body = try JSONSerialization.jsonObject(with: try #require(StubURLProtocol.lastBody)) as? [String: Any]
        #expect(body?["source_id"] as? String == "src")
        #expect(body?["chapter_key"] as? String == "c1")
        #expect(body?["force"] as? Bool == false)
    }

    @Test func serverErrorDetailIsSurfaced() async {
        StubURLProtocol.handler = { _ in (502, Data(#"{"detail":"แปลไม่สำเร็จ"}"#.utf8)) }
        await #expect(throws: TranslationError.server("แปลไม่สำเร็จ")) {
            try await client().translate(request)
        }
    }

    @Test func unauthorizedDetailIsSurfaced() async {
        StubURLProtocol.handler = { _ in (401, Data(#"{"detail":"token ไม่ถูกต้อง"}"#.utf8)) }
        await #expect(throws: TranslationError.server("token ไม่ถูกต้อง")) {
            try await client().translate(request)
        }
    }

    @Test func malformedResponseGivesGenericError() async {
        StubURLProtocol.handler = { _ in (500, Data("<html>".utf8)) }
        await #expect(throws: TranslationError.server("เซิร์ฟเวอร์แปลตอบกลับผิดรูปแบบ (HTTP 500)")) {
            try await client().translate(request)
        }
    }

    @Test func missingTokenIsNotConfigured() async {
        await #expect(throws: TranslationError.notConfigured) {
            try await client(token: "").translate(request)
        }
    }
}
