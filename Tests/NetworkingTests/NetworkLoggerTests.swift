//
//  NetworkLoggerTests.swift
//  NetworkingTests
//

import Testing
import Foundation
@testable import Networking

@Suite("NetworkLogger Tests")
struct NetworkLoggerTests {

    // MARK: - Initialization

    @Test("Default logger is disabled")
    func defaultDisabled() {
        let logger = NetworkLogger()
        #expect(logger.isEnabled.value == false)
    }

    @Test("Default log level is verbose")
    func defaultVerbose() {
        let logger = NetworkLogger()
        #expect(logger.logLevel.value == .verbose)
    }

    @Test("Logger can be initialized enabled")
    func initEnabled() {
        let logger = NetworkLogger(isEnabled: true)
        #expect(logger.isEnabled.value == true)
    }

    @Test("Logger can be initialized with minimal level")
    func initMinimal() {
        let logger = NetworkLogger(isEnabled: true, logLevel: .minimal)
        #expect(logger.logLevel.value == .minimal)
    }

    // MARK: - Runtime Toggle

    @Test("isEnabled can be toggled at runtime")
    func toggleEnabled() {
        let logger = NetworkLogger()

        #expect(logger.isEnabled.value == false)
        logger.isEnabled.value = true
        #expect(logger.isEnabled.value == true)
        logger.isEnabled.value = false
        #expect(logger.isEnabled.value == false)
    }

    @Test("logLevel can be changed at runtime")
    func toggleLogLevel() {
        let logger = NetworkLogger()

        #expect(logger.logLevel.value == .verbose)
        logger.logLevel.value = .minimal
        #expect(logger.logLevel.value == .minimal)
        logger.logLevel.value = .verbose
        #expect(logger.logLevel.value == .verbose)
    }

    // MARK: - Shared Instance

    @Test("Shared instance is consistent")
    func sharedInstance() {
        let a = NetworkLogger.shared
        let b = NetworkLogger.shared

        // Both references point to the same instance
        #expect(a === b)
    }

    // MARK: - ManagedAtomic

    @Test("ManagedAtomic stores and retrieves values")
    func atomicBasic() {
        let atomic = ManagedAtomic<Int>(42)
        #expect(atomic.value == 42)

        atomic.value = 100
        #expect(atomic.value == 100)
    }

    @Test("ManagedAtomic works with strings")
    func atomicString() {
        let atomic = ManagedAtomic<String>("hello")
        #expect(atomic.value == "hello")

        atomic.value = "world"
        #expect(atomic.value == "world")
    }

    // MARK: - Log Methods Don't Crash When Disabled

    @Test("Logging methods are safe when disabled")
    func logMethodsSafeWhenDisabled() {
        let logger = NetworkLogger(isEnabled: false)
        let request = URLRequest(url: URL(string: "https://example.com")!)
        let response = HTTPURLResponse(
            url: URL(string: "https://example.com")!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        let data = "{}".data(using: .utf8)!

        // These should simply return without crashing
        logger.logRequest(request)
        logger.logResponse(response, data: data, for: "https://example.com")
        logger.logErrorResponse(statusCode: 500, data: data, for: "https://example.com")
        logger.logNetworkError(ApiError.unknown, for: "https://example.com")
    }

    @Test("Logging methods are safe when enabled")
    func logMethodsSafeWhenEnabled() {
        let logger = NetworkLogger(isEnabled: true, logLevel: .verbose)
        let request = URLRequest(url: URL(string: "https://example.com/test")!)
        let response = HTTPURLResponse(
            url: URL(string: "https://example.com/test")!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        let jsonData = "{\"key\": \"value\"}".data(using: .utf8)!
        let binaryData = Data([0x00, 0x01, 0x02])

        // These should print without crashing
        logger.logRequest(request)
        logger.logResponse(response, data: jsonData, for: "https://example.com/test")
        logger.logResponse(response, data: binaryData, for: "https://example.com/test")
        logger.logErrorResponse(statusCode: 404, data: jsonData, for: "https://example.com/test")
        logger.logNetworkError(ApiError.notFound, for: "https://example.com/test")
    }
}
