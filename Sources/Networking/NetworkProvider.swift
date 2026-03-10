//
//  NetworkProvider.swift
//  Networking
//

import Foundation

// MARK: - Network Provider Protocol

/// Abstraction over the networking client. Conform to this protocol
/// to provide your own implementation or for mocking in tests.
public protocol NetworkProvider: Sendable {
    /// Executes the request described by the given endpoint and returns raw data.
    /// - Parameter endPoint: An `APIBuilder` describing the request.
    /// - Returns: The response `Data`.
    func request(from endPoint: APIBuilder) async throws -> Data
}

// MARK: - API Builder Protocol

/// Describes a single API request. Implement this protocol for each
/// endpoint group in your application.
///
/// Example:
/// ```swift
/// enum UserAPI: APIBuilder {
///     case getProfile(id: String)
///     case updateProfile(id: String, body: Data)
///
///     var url: URL { /* … */ }
///     var method: HttpMethod { /* … */ }
///     var body: Data? { /* … */ }
///     var headers: [String: String]? { /* … */ }
///     var urlRequest: URLRequest? { /* … */ }
/// }
/// ```
public protocol APIBuilder: Sendable {
    /// The fully-qualified URL for this request.
    var url: URL { get }

    /// The HTTP method to use.
    var method: HttpMethod { get }

    /// Optional request body data.
    var body: Data? { get }

    /// Optional additional headers (merged with configuration defaults).
    var headers: [String: String]? { get }

    /// A pre-built `URLRequest`. Return `nil` if the URL is invalid.
    var urlRequest: URLRequest? { get }
}
