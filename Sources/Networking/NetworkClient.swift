//
//  NetworkClient.swift
//  Networking
//

import Foundation

/// The main networking client. Uses `URLSession` under the hood and
/// integrates with `NetworkLogger` for runtime-togglable debug output.
///
/// Usage:
/// ```swift
/// // 1. Enable logging (optional)
/// NetworkLogger.shared.isEnabled.value = true
///
/// // 2. Create a client
/// let client = NetworkClient()
///
/// // 3. Make requests
/// let data = try await client.request(from: MyAPI.getItems)
/// ```
public final class NetworkClient: NetworkProvider {

    // MARK: - Properties

    private let session: URLSession
    private let logger: NetworkLogger

    // MARK: - Init

    /// Creates a new `NetworkClient`.
    /// - Parameters:
    ///   - session: The `URLSession` to use. Defaults to `.shared`.
    ///   - logger: The logger instance. Defaults to `NetworkLogger.shared`.
    public init(
        session: URLSession = .shared,
        logger: NetworkLogger = .shared
    ) {
        self.session = session
        self.logger = logger
    }

    // MARK: - NetworkProvider

    /// Executes the request and returns the raw response data.
    /// Throws an `ApiError` for non-2xx status codes.
    public func request(from endPoint: APIBuilder) async throws -> Data {
        guard let urlRequest = endPoint.urlRequest else {
            throw NetworkError.invalidURL
        }

        let urlString = urlRequest.url?.absoluteString ?? "Unknown URL"

        // Log outgoing request
        logger.logRequest(urlRequest)

        do {
            let (data, response) = try await session.data(for: urlRequest)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw ApiError.unknown
            }

            if (200...299).contains(httpResponse.statusCode) {
                // Log success
                logger.logResponse(httpResponse, data: data, for: urlString)
                return data
            } else {
                // Log error response
                logger.logErrorResponse(
                    statusCode: httpResponse.statusCode,
                    data: data,
                    for: urlString
                )

                throw Self.mapStatusCode(httpResponse.statusCode, data: data)
            }
        } catch let error as ApiError {
            throw error
        } catch let error as NetworkError {
            throw error
        } catch {
            // Log network-level failure
            logger.logNetworkError(error, for: urlString)
            throw error
        }
    }

    // MARK: - Helpers

    /// Maps an HTTP status code to the corresponding `ApiError`.
    private static func mapStatusCode(_ statusCode: Int, data: Data) -> ApiError {
        switch statusCode {
        case 400: return .badRequest
        case 401: return .unauthorized
        case 403: return .forbidden
        case 404: return .notFound
        case 500: return .internalServerError
        case 502: return .badGateway
        case 503: return .serviceUnavailable
        case 504: return .gatewayTimeOut
        default:  return .unidentified(data: data)
        }
    }
}
