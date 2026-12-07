//
//  AuthService.swift
//  Matchday Oracle
//
//  Created by Magd on 07/12/2026.
//

import Foundation

struct AuthService {
// A `struct`, not a class: it holds no changing state, only a reference to the shared client.
// Making one is basically free, so each screen can create its own with `AuthService()`.
// Its job: one method per auth endpoint, and anything to do after sign-in (like saving tokens).
// It knows the paths and models. It does NOT know about headers, status codes or JSON encoding;
// that's APIClient's job.

    private let client = APIClient.shared
    // The one shared APIClient. Every service uses the same instance, so they all share the token refresh.
    // `private`: screens can't reach past the service to call the client directly.

    func signIn(email: String, password: String) async throws -> AuthSession {
    // The screen calls this with what the user typed.
    // `async`: it waits for the network without blocking the UI.
    // `throws`: it passes on errors from APIClient (APIError, or URLError for no internet).
    // `-> AuthSession`: it returns the tokens, in case the caller wants them (e.g. to check `isNewUser`).

        let session: AuthSession = try await client.post("/v1/auth/email/signin",
        // `client.post` is the generic POST verb. Writing `let session: AuthSession` tells Swift
        // that the generic type T is AuthSession, so the client decodes the response JSON into one.
        // `try await`: wait for it, and pass any error up to the caller.
        // We're calling into an actor, so `await` is required even apart from the network wait.

                                                         body: SignInBody(email: email, password: password),
        // The request body. The client encodes it as {"email": "…", "password": "…"}.
        // A small struct instead of a dictionary: the compiler checks the field names and types.

                                                         auth: false)
        // Don't attach an access token: the user doesn't have one yet; that's why they're signing in.
        // It also means a 401 here (wrong password) is NOT treated as "token expired", so the client
        // doesn't try a refresh. It throws APIError("invalid_credentials") straight to the screen.

        Keychain.save(session)
        // Store the access and refresh tokens securely. From now on, every request with `auth: true`
        // picks up the access token automatically, and the splash's `prepare` can see the user is signed in.
        // Saving here, not in the screen, means every sign-in path (email now, Apple/Google later)
        // saves tokens the same way, and no screen can forget to.

        return session
        // Hand the tokens back. Your LoginViewController ignores them with `_ =`, which is fine.
    }
}
