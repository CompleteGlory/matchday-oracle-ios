//
//  AuthSession.swift
//  Matchday Oracle
//
//  Created by Magd on 07/12/2026.
//

import Foundation

nonisolated struct AuthSession: Decodable, Sendable {
// What the server sends back after sign-in or refresh. `Decodable` = can be built from JSON.
// `nonisolated`: the app defaults to MainActor isolation, but APIClient (an actor) decodes this
// off the main actor, so the conformance must not be tied to the main actor.
// The JSON has more fields (`user`, …). The decoder ignores anything that isn't declared here.

    let accessToken: String
    // From "access_token" (the client's decoder converts snake_case to camelCase).
    // Short-lived (1 hour). Sent as `Authorization: Bearer …` on protected requests.

    let refreshToken: String
    // From "refresh_token". Long-lived and single-use: trades for a new pair when the access token expires.

    let expiresIn: Int
    // From "expires_in": seconds until the access token expires (3600).
    // Not used yet, because the client refreshes on a 401 instead of tracking the expiry time.

    let isNewUser: Bool
    // From "is_new_user". Always false for email sign-in. Useful later for Apple/Google sign-in,
    // where it tells you whether to show onboarding (pick a favourite team, etc.).
}

nonisolated struct SignInBody: Encodable, Sendable {
// What we send. `Encodable` = can be turned into JSON.
    let email: String
    let password: String
    // These names already match the API's keys ("email", "password"), so there's nothing to convert.
}

nonisolated struct RefreshBody: Encodable, Sendable {
    let refreshToken: String
    // The client's encoder converts it to "refresh_token". APIClient uses this, not the service,
    // but it lives here because it belongs to the auth endpoints.
}
