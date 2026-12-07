//
//  APIClient.swift
//  Matchday Oracle
//
//  Created by Magd on 07/12/2026.
//

import Foundation
// Foundation has URL, URLRequest, URLSession, JSONEncoder and JSONDecoder. No UIKit, because networking has no UI.

/// Every request in the app goes through here.
actor APIClient {
// `actor` instead of `class`: only one piece of code can use the actor's properties at a time.
// That matters for `refreshTask` below. If two requests get a 401 at the same moment, they can't both start a
// refresh, because the actor makes them take turns reading and writing it.
// Callers outside the actor must use `await` to call it, which you already do: `try await client.post(...)`.

    static let shared = APIClient()
    // One shared instance for the whole app (a singleton). Every service uses the same client,
    // so they all share the same refresh state.

    private let baseURL = URL(string: "https://api-production-809397ef.up.railway.app")!
    // The server's address. Every path ("/v1/me") is added to it.
    // `!` force-unwraps: URL(string:) returns an optional, but this literal is always valid, so it can't crash.

    private let session = URLSession.shared
    // Apple's built-in HTTP client. `.shared` is the default one, fine for JSON APIs.
    // Keeping it in a property means you could later pass a custom or fake session for tests.

    private var refreshTask: Task<Void, Error>?
    // The token refresh that's currently running, if any. nil = none running.
    // `Task<Void, Error>`: async work that returns nothing on success and can throw an error.

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        return e
    }()
    // Turns Swift structs into JSON for request bodies.
    // `{ ... }()` is a closure that runs once to build and configure the value: a neat way to set it up in one place.
    // `.convertToSnakeCase`: Swift's `refreshToken` is sent as `refresh_token`, which is what the API expects.

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()
    // The opposite direction: JSON responses into Swift structs. `access_token` fills `accessToken`.
    // Your models can use normal Swift names without CodingKeys.

    // MARK: - The four verbs
    // Each one is a thin wrapper that only picks the HTTP method. All the real work is in send().

    func get<T: Decodable>(_ path: String, query: [String: String] = [:], auth: Bool = true) async throws -> T {
    // `<T: Decodable>`: generic. T is "whatever type you want back", as long as it can be decoded from JSON.
    //   Swift works out T from where you put the result: `let user: User = try await client.get(...)` makes T = User.
    // `_ path`: the `_` means no label at the call site, so you write `get("/v1/me")` not `get(path: "/v1/me")`.
    // `query`: URL parameters like ?gameweek=12. Defaults to empty, so you can leave it out.
    // `auth`: whether to send the access token. Defaults to true because most endpoints need it.
    // `async throws -> T`: it waits for the network, can fail, and returns your model.

        try await send(.get, path, query: query, auth: auth)
        // Hands everything to send() with the GET method. GET has no body.
    }

    func post<T: Decodable>(_ path: String, body: (any Encodable)? = nil, auth: Bool = true) async throws -> T {
    // `body: (any Encodable)?`: any struct that can be turned into JSON, such as SignInBody or RefreshBody,
    //   or nil for no body. `any Encodable` means "some type that conforms to Encodable, decided at runtime".

        try await send(.post, path, body: body, auth: auth)
    }

    func put<T: Decodable>(_ path: String, body: (any Encodable)? = nil, auth: Bool = true) async throws -> T {
        try await send(.put, path, body: body, auth: auth)
        // Same as post, with PUT: usually "replace this resource".
    }

    func delete<T: Decodable>(_ path: String, body: (any Encodable)? = nil, auth: Bool = true) async throws -> T {
        try await send(.delete, path, body: body, auth: auth)
        // Same pattern, with DELETE. Usually T = EmptyResponse, because the server answers 204 No Content.
    }

    // MARK: - The one place a request is built

    private func send<T: Decodable>(_ method: HTTPMethod,
                                    _ path: String,
                                    query: [String: String] = [:],
                                    body: (any Encodable)? = nil,
                                    auth: Bool,
                                    canRetry: Bool = true) async throws -> T {
    // `private`: services can't call send() directly. They go through the four verbs, which keeps the API small.
    // `canRetry`: true on the first attempt, false on the retry after a refresh, so it can never loop forever.

        // 1. URL + query string
        var url = baseURL.appending(path: path)
        // https://api-…railway.app + /v1/me → https://api-…railway.app/v1/me
        // `var` because we might add query items next.

        if !query.isEmpty {
            url.append(queryItems: query.map { URLQueryItem(name: $0.key, value: $0.value) })
        }
        // Turns ["gameweek": "12"] into ?gameweek=12.
        // `query.map { ... }` turns each key-value pair into a URLQueryItem. `$0` is the current pair.
        // URLQueryItem also percent-encodes special characters (spaces, &, etc.) for you.

        // 2. Method, headers, body
        var request = URLRequest(url: url)
        // A request description: URL, method, headers and body. Nothing is sent yet.

        request.httpMethod = method.rawValue
        // "GET", "POST", etc., taken from the HTTPMethod enum's raw string.

        request.timeoutInterval = 15
        // Give up after 15 seconds without a response (the default is 60, too long to stare at a spinner).
        // A timeout throws a URLError, which your screen shows as "Couldn't connect".

        request.setValue("application/json", forHTTPHeaderField: "Accept")
        // Tells the server "answer me in JSON".

        if let body {
        // Only if a body was passed. `if let body` is shorthand for `if let body = body`.

            request.httpBody = try encoder.encode(body)
            // SignInBody(email:, password:) → {"email":"…","password":"…"} as bytes (Data).
            // `try` because encoding can fail in theory (for example an invalid number).

            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            // Tells the server "the body I'm sending is JSON". Without it, FastAPI won't parse the body.
        }

        if auth, let token = await Keychain.accessToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        // For protected endpoints, attach the access token as the API expects: `Authorization: Bearer <token>`.
        // The comma in `if` means AND: auth is true AND there is a saved token.
        // If there's no token, the request goes without one and the server answers 401.

        // 3. Send
        let (data, response) = try await session.data(for: request)
        // Actually sends the request and waits. Returns the body bytes (data) and the response metadata.
        // It throws only for transport problems (no internet, timeout), NOT for 4xx/5xx:
        // an error status is still a "successful" HTTP exchange, so we check the status ourselves below.

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        // `response` is the general URLResponse type. `as? HTTPURLResponse` casts it to the HTTP version,
        // which has `statusCode` (200, 401, 404…). `?? 0` uses 0 if the cast somehow fails.

        // 4. Access token expired → refresh once, then repeat the same request
        if status == 401, auth, canRetry {
        // 401 = "your token is missing or expired". We only try to fix it when:
        //  - the request used auth (a 401 from sign-in means wrong password, not an expired token)
        //  - this is the first attempt (canRetry), so a second 401 doesn't loop forever.

            try await refreshTokens()
            // Gets a new access token with the refresh token and saves it. Throws `signedOut` if that fails.

            return try await send(method, path, query: query, body: body, auth: auth, canRetry: false)
            // Repeat exactly the same request. It rebuilds the URLRequest, so it picks up the NEW token from the Keychain.
            // `canRetry: false`: if this also gets a 401, it falls through to the error handling below.
            // The calling screen never knows a refresh happened. It just gets its data.
        }

        // 5. Errors → APIError
        guard (200..<300).contains(status) else {
        // `200..<300` is every 2xx code (success). `guard … else` handles the failure case and must leave the function.

            var error = (try? decoder.decode(ErrorBody.self, from: data).error)
                ?? APIError(code: "http_\(status)", message: "Something went wrong. Try again.")
            // First try to read the API's own error JSON: {"error": {"code": "...", "message": "..."}}.
            // `try?` turns a decoding failure into nil instead of throwing.
            // If that fails (for example Railway returns an HTML 502 page), `??` uses a generic error
            // with a code like "http_502", so the screen still gets something useful.
            // `var` because we set `status` on the next line.

            error.status = status
            // Keep the HTTP status too, so code can check `error.status == 401`.

            throw error
            // The caller's `catch let error as APIError` receives this.
        }

        // 6. 204 No Content
        if data.isEmpty, let empty = EmptyResponse() as? T { return empty }
        // Some endpoints (delete device, sign out) succeed with an empty body. Decoding empty data would throw.
        // `EmptyResponse() as? T` succeeds only if the caller asked for EmptyResponse. Then we return it
        // without decoding. If they asked for something else, the cast is nil and we fall through.

        // 7. Success → your model
        return try decoder.decode(T.self, from: data)
        // Turns the JSON into the type the caller asked for (AuthSession, User, [Team], …).
        // `T.self` is the type itself, passed as a value. Throws a DecodingError if the JSON doesn't match the struct.
    }

    // MARK: - Token refresh

    private func refreshTokens() async throws {
        if let refreshTask { return try await refreshTask.value }
        // A refresh is already running (another request got a 401 first)? Don't start a second one.
        // Wait for that one to finish and share its result. `.value` waits for the task and rethrows its error.
        // Why it matters: your API makes each refresh token single-use. If two refreshes sent the same old token,
        // the second would count as reuse and sign the user out everywhere.

        let task = Task { try await performRefresh() }
        // Start the refresh as a Task so that other callers can find it in `refreshTask` and wait on it.

        refreshTask = task
        // Store it. Any 401 that arrives while it's running hits the `if let` above and waits.

        defer { refreshTask = nil }
        // When this function ends, successfully or not, clear it, so a later expiry (an hour from now) starts a new one.

        try await task.value
        // Wait for the refresh. If it threw (signed out), the error goes up to send() and then to the screen.
    }

    private func performRefresh() async throws {
        guard let refreshToken = await Keychain.refreshToken else { throw APIError.signedOut }
        // No refresh token saved (never signed in, or signed out): nothing to refresh with.

        do {
            let session: AuthSession = try await send(.post, "/v1/auth/refresh",
                                                      body: RefreshBody(refreshToken: refreshToken),
                                                      auth: false)
            // Reuses send() for the refresh call itself: POST {"refresh_token": "..."}.
            // `auth: false`: the old access token is expired, so don't send it. This also means a 401 here
            // won't trigger another refresh, so there's no infinite loop.
            // `let session: AuthSession` tells send() that T = AuthSession.

            await Keychain.save(session)
            // Store BOTH new tokens. The refresh token rotates, so the old one is now useless. Always keep the newest.

        } catch let error as APIError where error.status == 401 {
        // Only for a 401 from the refresh endpoint: the refresh token itself is invalid or expired.
        // Other errors (no internet, 500) skip this block and are thrown as they are, because the user
        // might still be signed in. It's just the network.

            await Keychain.clear()
            // Remove the dead tokens.

            throw APIError.signedOut
            // A clear signal for the app to show the Sign in screen.
        }
    }
}
