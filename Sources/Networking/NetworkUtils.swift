//
//  NetworkUtils.swift
//  Networking
//

import Foundation

// MARK: - API Error

/// Errors returned by the networking layer based on HTTP status codes.
public enum ApiError: Error, Equatable, Sendable {
    case unknown
    case notFound
    case unauthorized
    case forbidden
    case badRequest
    case internalServerError
    case badGateway
    case serviceUnavailable
    case gatewayTimeOut
    case unidentified(data: Data)

    /// A human-readable description of the error.
    public var description: String {
        switch self {
        case .unknown:              return "Unknown error"
        case .notFound:             return "Not Found"
        case .unauthorized:         return "Unauthorized"
        case .forbidden:            return "Forbidden"
        case .badRequest:           return "Bad Request"
        case .internalServerError:  return "Internal Server Error"
        case .badGateway:           return "Bad Gateway"
        case .serviceUnavailable:   return "Service Unavailable"
        case .gatewayTimeOut:       return "Gateway Time Out"
        case .unidentified:         return "Unidentified error"
        }
    }
}

extension ApiError: LocalizedError {
    public var errorDescription: String? { description }
}

// MARK: - HTTP Method

/// Supported HTTP methods.
public enum HttpMethod: String, Sendable {
    case GET
    case POST
    case PUT
    case PATCH
    case DELETE
}

// MARK: - Network Error

/// Additional networking errors not tied to HTTP status codes.
public enum NetworkError: Error, Sendable {
    case invalidURL
    case invalidImageUrl
}
