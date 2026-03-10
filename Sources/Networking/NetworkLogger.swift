//
//  NetworkLogger.swift
//  Networking
//

import Foundation

/// Runtime-togglable network debug logger.
///
/// Enable/disable at any point during the app lifecycle:
/// ```swift
/// NetworkLogger.shared.isEnabled = true
/// NetworkLogger.shared.logLevel = .verbose
/// ```
public final class NetworkLogger: Sendable {

    // MARK: - Log Level

    /// Controls how much detail is printed.
    public enum LogLevel: Sendable {
        /// Prints request method/URL and response status code only.
        case minimal
        /// Prints headers, request body, and full response body.
        case verbose
    }

    // MARK: - Singleton

    /// Shared logger instance.
    public static let shared = NetworkLogger()

    // MARK: - Configuration

    /// Toggle debug logging on or off at runtime. Default is `false`.
    public let isEnabled: ManagedAtomic<Bool>

    /// Controls the verbosity of the output. Default is `.verbose`.
    public let logLevel: ManagedAtomic<LogLevel>

    // MARK: - Init

    public init(isEnabled: Bool = false, logLevel: LogLevel = .verbose) {
        self.isEnabled = ManagedAtomic(isEnabled)
        self.logLevel = ManagedAtomic(logLevel)
    }

    // MARK: - Logging Methods

    /// Log an outgoing request.
    func logRequest(_ request: URLRequest) {
        guard isEnabled.value else { return }

        let url = request.url?.absoluteString ?? "Unknown URL"
        let method = request.httpMethod ?? "GET"

        print("🚀 REQUEST [\(method)]: \(url)")

        guard logLevel.value == .verbose else { return }

        if let headers = request.allHTTPHeaderFields, !headers.isEmpty {
            print("📋 HEADERS: \(headers)")
        }
        if let body = request.httpBody, let bodyString = String(data: body, encoding: .utf8) {
            print("📦 BODY: \(bodyString)")
        }
    }

    /// Log a successful response.
    func logResponse(_ response: HTTPURLResponse, data: Data, for url: String) {
        guard isEnabled.value else { return }

        print("✅ RESPONSE [\(response.statusCode)]: \(url)")

        guard logLevel.value == .verbose else { return }

        if let jsonString = String(data: data, encoding: .utf8),
           let first = jsonString.first, first == "{" || first == "[" {
            print("📄 DATA: \(jsonString)")
        } else {
            print("🖼️ DATA: Binary/Image data (\(data.count) bytes)")
        }
    }

    /// Log an error response.
    func logErrorResponse(statusCode: Int, data: Data, for url: String) {
        guard isEnabled.value else { return }

        print("❌ ERROR RESPONSE [\(statusCode)]: \(url)")

        guard logLevel.value == .verbose else { return }

        if let errorString = String(data: data, encoding: .utf8) {
            print("⚠️ ERROR DATA: \(errorString)")
        }
    }

    /// Log a network-level failure.
    func logNetworkError(_ error: Error, for url: String) {
        guard isEnabled.value else { return }

        print("🛑 NETWORK ERROR: \(error.localizedDescription) for \(url)")
    }
}

// MARK: - Thread-safe Atomic Wrapper

/// A simple thread-safe wrapper for mutable values used by `NetworkLogger`.
public final class ManagedAtomic<Value>: @unchecked Sendable {

    private let lock = NSLock()
    private var _value: Value

    public init(_ value: Value) {
        self._value = value
    }

    /// Read or write the wrapped value in a thread-safe manner.
    public var value: Value {
        get {
            lock.lock()
            defer { lock.unlock() }
            return _value
        }
        set {
            lock.lock()
            defer { lock.unlock() }
            _value = newValue
        }
    }
}
