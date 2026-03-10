//
//  NetworkConfigurationTests.swift
//  NetworkingTests
//

import Testing
import Foundation
@testable import Networking

@Suite("NetworkConfiguration Tests")
struct NetworkConfigurationTests {

    // MARK: - Initialization

    @Test("Default headers and timeout are applied")
    func defaultInit() {
        let config = NetworkConfiguration(baseURL: "https://api.example.com")

        #expect(config.baseURL == "https://api.example.com")
        #expect(config.defaultHeaders["Accept"] == "application/json")
        #expect(config.defaultHeaders["Content-Type"] == "application/json")
        #expect(config.timeoutInterval == 30)
    }

    @Test("Custom headers and timeout override defaults")
    func customInit() {
        let config = NetworkConfiguration(
            baseURL: "https://custom.api.com",
            defaultHeaders: ["Authorization": "Bearer token123"],
            timeoutInterval: 60
        )

        #expect(config.baseURL == "https://custom.api.com")
        #expect(config.defaultHeaders["Authorization"] == "Bearer token123")
        #expect(config.defaultHeaders["Accept"] == nil)
        #expect(config.timeoutInterval == 60)
    }

    // MARK: - URL Building

    @Test("buildURL appends path correctly")
    func buildURLString() {
        let config = NetworkConfiguration(baseURL: "https://api.example.com/v1")
        let result: String = config.buildURL(path: "users/123")

        #expect(result == "https://api.example.com/v1/users/123")
    }

    @Test("buildURL strips duplicate slashes")
    func buildURLLeadingSlash() {
        let config = NetworkConfiguration(baseURL: "https://api.example.com/v1/")
        let result: String = config.buildURL(path: "/users/123")

        #expect(result == "https://api.example.com/v1/users/123")
    }

    @Test("buildURL handles trailing slash on baseURL")
    func buildURLTrailingSlash() {
        let config = NetworkConfiguration(baseURL: "https://api.example.com/")
        let result: String = config.buildURL(path: "items")

        #expect(result == "https://api.example.com/items")
    }

    @Test("buildURL returns valid URL object")
    func buildURLObject() {
        let config = NetworkConfiguration(baseURL: "https://api.example.com")
        let url: URL? = config.buildURL(path: "health")

        #expect(url != nil)
        #expect(url?.absoluteString == "https://api.example.com/health")
    }

    @Test("buildURL with empty path")
    func buildURLEmptyPath() {
        let config = NetworkConfiguration(baseURL: "https://api.example.com")
        let result: String = config.buildURL(path: "")

        #expect(result == "https://api.example.com/")
    }
}
