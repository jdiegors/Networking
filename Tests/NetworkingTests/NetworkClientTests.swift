//
//  NetworkClientTests.swift
//  NetworkingTests
//

import Testing
import Foundation
@testable import Networking

// MARK: - Mock URLProtocol

/// A custom `URLProtocol` subclass that intercepts URL requests
/// and returns responses based on the request URL for testing.
/// Uses a thread-safe dictionary keyed by URL to avoid concurrency issues.
final class MockURLProtocol: URLProtocol, @unchecked Sendable {

    /// Thread-safe storage for mock handlers keyed by URL string.
    private static let lock = NSLock()
    private static var handlers: [String: (URLRequest) throws -> (HTTPURLResponse, Data)] = [:]

    /// Register a mock handler for a specific URL.
    static func register(
        for urlString: String,
        handler: @escaping (URLRequest) throws -> (HTTPURLResponse, Data)
    ) {
        lock.lock()
        defer { lock.unlock() }
        handlers[urlString] = handler
    }

    /// Remove a registered handler.
    static func unregister(for urlString: String) {
        lock.lock()
        defer { lock.unlock() }
        handlers[urlString] = nil
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let urlString = request.url?.absoluteString ?? ""

        MockURLProtocol.lock.lock()
        let handler = MockURLProtocol.handlers[urlString]
        MockURLProtocol.lock.unlock()

        guard let handler else {
            client?.urlProtocol(self, didFailWithError: ApiError.unknown)
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

// MARK: - Mock APIBuilder

/// A simple mock endpoint for testing.
/// Each test uses a unique URL to avoid handler collisions.
struct MockEndpoint: APIBuilder {
    let url: URL
    let method: HttpMethod
    let body: Data?
    let headers: [String: String]?

    var urlRequest: URLRequest? {
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.httpBody = body
        headers?.forEach { request.setValue($1, forHTTPHeaderField: $0) }
        return request
    }
}

// MARK: - Invalid Endpoint (nil urlRequest)

struct InvalidEndpoint: APIBuilder {
    var url: URL { URL(string: "https://invalid.com")! }
    var method: HttpMethod { .GET }
    var body: Data? { nil }
    var headers: [String: String]? { nil }
    var urlRequest: URLRequest? { nil }
}

// MARK: - Test Helpers

private func makeClient() -> NetworkClient {
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [MockURLProtocol.self]
    let session = URLSession(configuration: config)
    let logger = NetworkLogger(isEnabled: false)
    return NetworkClient(session: session, logger: logger)
}

/// Creates a unique URL for a test, registers a mock handler, and returns the endpoint.
private func mockEndpoint(
    id: String,
    statusCode: Int,
    data: Data = "{}".data(using: .utf8)!,
    method: HttpMethod = .GET,
    body: Data? = nil,
    headers: [String: String]? = nil
) -> MockEndpoint {
    let urlString = "https://mock.api.com/test/\(id)"
    MockURLProtocol.register(for: urlString) { _ in
        let response = HTTPURLResponse(
            url: URL(string: urlString)!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
        return (response, data)
    }
    return MockEndpoint(
        url: URL(string: urlString)!,
        method: method,
        body: body,
        headers: headers
    )
}

// MARK: - Tests

@Suite("NetworkClient Tests")
struct NetworkClientTests {

    // MARK: - Successful Requests

    @Test("Successful GET returns data")
    func successfulGet() async throws {
        let expectedData = "{\"name\":\"test\"}".data(using: .utf8)!
        let endpoint = mockEndpoint(id: "get-200", statusCode: 200, data: expectedData)

        let client = makeClient()
        let data = try await client.request(from: endpoint)

        #expect(data == expectedData)
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("Successful POST returns data")
    func successfulPost() async throws {
        let expectedData = "{\"id\":1}".data(using: .utf8)!
        let postBody = try JSONEncoder().encode(["key": "value"])
        let endpoint = mockEndpoint(
            id: "post-201",
            statusCode: 201,
            data: expectedData,
            method: .POST,
            body: postBody,
            headers: ["Content-Type": "application/json"]
        )

        let client = makeClient()
        let data = try await client.request(from: endpoint)

        #expect(data == expectedData)
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("All 2xx status codes succeed", arguments: [
        ("2xx-200", 200),
        ("2xx-201", 201),
        ("2xx-204", 204),
        ("2xx-299", 299),
    ])
    func successStatusCodes(id: String, statusCode: Int) async throws {
        let endpoint = mockEndpoint(id: id, statusCode: statusCode)

        let client = makeClient()
        let data = try await client.request(from: endpoint)

        #expect(data.count > 0)
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    // MARK: - Error Responses

    @Test("400 throws badRequest")
    func error400() async {
        let endpoint = mockEndpoint(id: "err-400", statusCode: 400)
        let client = makeClient()

        await #expect(throws: ApiError.badRequest) {
            try await client.request(from: endpoint)
        }
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("401 throws unauthorized")
    func error401() async {
        let endpoint = mockEndpoint(id: "err-401", statusCode: 401)
        let client = makeClient()

        await #expect(throws: ApiError.unauthorized) {
            try await client.request(from: endpoint)
        }
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("403 throws forbidden")
    func error403() async {
        let endpoint = mockEndpoint(id: "err-403", statusCode: 403)
        let client = makeClient()

        await #expect(throws: ApiError.forbidden) {
            try await client.request(from: endpoint)
        }
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("404 throws notFound")
    func error404() async {
        let endpoint = mockEndpoint(id: "err-404", statusCode: 404)
        let client = makeClient()

        await #expect(throws: ApiError.notFound) {
            try await client.request(from: endpoint)
        }
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("500 throws internalServerError")
    func error500() async {
        let endpoint = mockEndpoint(id: "err-500", statusCode: 500)
        let client = makeClient()

        await #expect(throws: ApiError.internalServerError) {
            try await client.request(from: endpoint)
        }
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("502 throws badGateway")
    func error502() async {
        let endpoint = mockEndpoint(id: "err-502", statusCode: 502)
        let client = makeClient()

        await #expect(throws: ApiError.badGateway) {
            try await client.request(from: endpoint)
        }
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("503 throws serviceUnavailable")
    func error503() async {
        let endpoint = mockEndpoint(id: "err-503", statusCode: 503)
        let client = makeClient()

        await #expect(throws: ApiError.serviceUnavailable) {
            try await client.request(from: endpoint)
        }
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("504 throws gatewayTimeOut")
    func error504() async {
        let endpoint = mockEndpoint(id: "err-504", statusCode: 504)
        let client = makeClient()

        await #expect(throws: ApiError.gatewayTimeOut) {
            try await client.request(from: endpoint)
        }
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("Unknown status code throws unidentified")
    func errorUnknownStatus() async throws {
        let errorData = "{\"error\":\"teapot\"}".data(using: .utf8)!
        let endpoint = mockEndpoint(id: "err-418", statusCode: 418, data: errorData)
        let client = makeClient()

        do {
            _ = try await client.request(from: endpoint)
            Issue.record("Expected error to be thrown")
        } catch let error as ApiError {
            #expect(error == .unidentified(data: errorData))
        }
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    // MARK: - Invalid Endpoint

    @Test("Nil urlRequest throws invalidURL")
    func invalidEndpoint() async {
        let client = makeClient()

        await #expect(throws: NetworkError.invalidURL) {
            try await client.request(from: InvalidEndpoint())
        }
    }

    // MARK: - Logger Integration

    @Test("Client works with logging enabled")
    func withLoggingEnabled() async throws {
        let endpoint = mockEndpoint(
            id: "log-verbose",
            statusCode: 200,
            data: "{\"logged\":true}".data(using: .utf8)!
        )

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)
        let logger = NetworkLogger(isEnabled: true, logLevel: .verbose)
        let client = NetworkClient(session: session, logger: logger)

        let data = try await client.request(from: endpoint)
        #expect(data.count > 0)
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }

    @Test("Client works with minimal logging")
    func withMinimalLogging() async throws {
        let endpoint = mockEndpoint(id: "log-minimal", statusCode: 200)

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: config)
        let logger = NetworkLogger(isEnabled: true, logLevel: .minimal)
        let client = NetworkClient(session: session, logger: logger)

        let data = try await client.request(from: endpoint)
        #expect(data.count > 0)
        MockURLProtocol.unregister(for: endpoint.url.absoluteString)
    }
}
