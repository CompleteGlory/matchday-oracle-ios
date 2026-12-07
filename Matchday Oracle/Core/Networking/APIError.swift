//
//  APIError.swift
//  Matchday Oracle
//
//  Created by Magd on 07/12/2026.
//

import Foundation

/// The API's error body: {"error": {"code": "...", "message": "..."}}
nonisolated struct APIError: Error, Decodable, Sendable {
    let code: String
    let message: String
    var status = 0

    private enum CodingKeys: String, CodingKey { case code, message }

    static let signedOut = APIError(code: "signed_out", message: "Please sign in again.")
}

/// Wraps APIError the way the server sends it.
nonisolated struct ErrorBody: Decodable, Sendable { let error: APIError }

/// Return type for endpoints that answer 204 No Content.
nonisolated struct EmptyResponse: Decodable, Sendable {}
