//
//  NetworkConfiguration.swift
//  Networking
//

import Foundation

/// Project-agnostic API configuration.
///
/// Create a configuration at app launch with your own base URL:
/// ```swift
/// let config = NetworkConfiguration(
///     baseURL: "https://api.myapp.com/v1",
///     defaultHeaders: ["Authorization": "Bearer <token>"],
///     timeoutInterval: 30
/// )
/// ```
public struct NetworkConfiguration: Sendable {

    // MARK: - Properties

    /// The base URL for all API requests (e.g. `"https://api.example.com/v1"`).
    public let baseURL: String

    /// Default headers attached to every request.
    public let defaultHeaders: [String: String]

    /// Request timeout in seconds.
    public let timeoutInterval: TimeInterval

    // MARK: - Init

    /// Creates a new network configuration.
    /// - Parameters:
    ///   - baseURL: The base URL for the API.
    ///   - defaultHeaders: Headers attached to all requests. Defaults to JSON accept/content-type.
    ///   - timeoutInterval: Timeout in seconds. Defaults to `30`.
    public init(
        baseURL: String,
        defaultHeaders: [String: String] = [
            "Accept": "application/json",
            "Content-Type": "application/json"
        ],
        timeoutInterval: TimeInterval = 30
    ) {
        self.baseURL = baseURL
        self.defaultHeaders = defaultHeaders
        self.timeoutInterval = timeoutInterval
    }

    // MARK: - URL Building

    /// Builds a full URL string by appending the given path to the base URL.
    /// - Parameter path: The API path (leading `/` is handled automatically).
    /// - Returns: Complete URL string.
    public func buildURL(path: String) -> String {
        let cleanBase = baseURL.hasSuffix("/") ? String(baseURL.dropLast()) : baseURL
        let cleanPath = path.hasPrefix("/") ? String(path.dropFirst()) : path
        return "\(cleanBase)/\(cleanPath)"
    }

    /// Builds a full `URL` by appending the given path to the base URL.
    /// - Parameter path: The API path.
    /// - Returns: A `URL` object, or `nil` if the resulting string is invalid.
    public func buildURL(path: String) -> URL? {
        return URL(string: buildURL(path: path))
    }
}
