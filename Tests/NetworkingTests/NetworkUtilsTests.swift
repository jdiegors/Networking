//
//  NetworkUtilsTests.swift
//  NetworkingTests
//

import Testing
import Foundation
@testable import Networking

@Suite("NetworkUtils Tests")
struct NetworkUtilsTests {

    // MARK: - ApiError

    @Test("ApiError descriptions are correct", arguments: [
        (ApiError.unknown, "Unknown error"),
        (ApiError.notFound, "Not Found"),
        (ApiError.unauthorized, "Unauthorized"),
        (ApiError.forbidden, "Forbidden"),
        (ApiError.badRequest, "Bad Request"),
        (ApiError.internalServerError, "Internal Server Error"),
        (ApiError.badGateway, "Bad Gateway"),
        (ApiError.serviceUnavailable, "Service Unavailable"),
        (ApiError.gatewayTimeOut, "Gateway Time Out"),
    ])
    func apiErrorDescription(error: ApiError, expected: String) {
        #expect(error.description == expected)
    }

    @Test("Unidentified error includes data")
    func unidentifiedError() {
        let data = "test error".data(using: .utf8)!
        let error = ApiError.unidentified(data: data)

        #expect(error.description == "Unidentified error")
    }

    @Test("ApiError conforms to LocalizedError")
    func apiErrorLocalizedError() {
        let error: Error = ApiError.notFound
        #expect(error.localizedDescription == "Not Found")
    }

    @Test("ApiError equality works for simple cases")
    func apiErrorEquality() {
        #expect(ApiError.notFound == ApiError.notFound)
        #expect(ApiError.notFound != ApiError.unauthorized)
    }

    @Test("ApiError equality works for unidentified with same data")
    func apiErrorEqualityUnidentified() {
        let data = "same".data(using: .utf8)!
        #expect(ApiError.unidentified(data: data) == ApiError.unidentified(data: data))
    }

    // MARK: - HttpMethod

    @Test("HttpMethod raw values match HTTP verbs")
    func httpMethodRawValues() {
        #expect(HttpMethod.GET.rawValue == "GET")
        #expect(HttpMethod.POST.rawValue == "POST")
        #expect(HttpMethod.PUT.rawValue == "PUT")
        #expect(HttpMethod.PATCH.rawValue == "PATCH")
        #expect(HttpMethod.DELETE.rawValue == "DELETE")
    }

    // MARK: - NetworkError

    @Test("NetworkError cases exist")
    func networkErrorCases() {
        let invalidURL = NetworkError.invalidURL
        let invalidImage = NetworkError.invalidImageUrl

        #expect(invalidURL is Error)
        #expect(invalidImage is Error)
    }
}
