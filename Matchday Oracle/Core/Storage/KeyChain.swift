//
//  KeyChain.swift
//  Matchday Oracle
//
//  Created by Magd on 07/12/2026.
//

import Foundation
// Data, String, Bundle.

import Security
// Apple's Security framework. The Keychain functions (SecItemAdd, SecItemCopyMatching, SecItemDelete)
// and their constants (kSecClass, …) come from here. It's a C API, which is why it looks unlike normal Swift.

/// Tokens go in the Keychain, never UserDefaults: it's encrypted and survives app updates.
enum Keychain {
// An `enum` with no cases: it can never be created (`Keychain()` won't compile).
// It's used purely as a namespace for static functions. A common Swift trick for "a bag of helpers".
// Why the Keychain: UserDefaults is a plain file anyone with the device backup can read.
// The Keychain is encrypted by iOS and locked to your app.

    private static let service = Bundle.main.bundleIdentifier ?? "MatchdayOracle"
    // Every Keychain item is labelled with a "service" (which app or feature it belongs to)
    // and an "account" (which item). We use your bundle ID, e.g. "com.you.MatchdayOracle".
    // `?? "MatchdayOracle"` is a fallback if the bundle ID is somehow missing (it never is in a real app).

    // MARK: - Public API

    static func save(_ session: AuthSession) {
        set(session.accessToken, for: "access_token")
        set(session.refreshToken, for: "refresh_token")
    }
    // Stores both tokens after sign-in or refresh. Called by AuthService.signIn and APIClient.performRefresh.
    // Two separate Keychain items, each named by its "account" key.

    static var refreshToken: String? { read("refresh_token") }
    // A read-only computed property: reading `Keychain.refreshToken` looks it up every time.
    // Optional: nil when the user has never signed in, or has signed out.
    // The splash's `prepare` can check this to decide between "try refresh" and "show Login".

    static var accessToken: String? { read("access_token") }
    // APIClient reads this for the `Authorization: Bearer …` header.

    static func clear() {
        delete("access_token")
        delete("refresh_token")
    }
    // Sign out: remove both. APIClient calls this when the refresh token is rejected.

    // MARK: - Keychain calls

    private static func set(_ value: String, for key: String) {
        delete(key)
        // Delete any old value first. SecItemAdd FAILS if an item with the same service + account already exists
        // (errSecDuplicateItem), so "delete then add" is the simplest way to overwrite.
        // (The alternative is SecItemUpdate, which takes more code for the same result.)

        let query: [CFString: Any] = [
        // The Keychain is driven by dictionaries. You describe the item with keys, and iOS does the rest.
        // `CFString` keys because it's a Core Foundation (C) API. The constants below are all CFStrings.

            kSecClass: kSecClassGenericPassword,
            // The kind of item. "Generic password" = an arbitrary secret string, which is the right kind for tokens.
            // (Other kinds include internet passwords, certificates and keys.)

            kSecAttrService: service,
            // Which app it belongs to (our bundle ID from above).

            kSecAttrAccount: key,
            // Which item: "access_token" or "refresh_token". Service + account together identify it uniquely.

            kSecValueData: Data(value.utf8),
            // The secret itself. The Keychain stores raw bytes, so the String is converted to UTF-8 Data.

            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlock,
            // When the item can be read. "After first unlock" = from the first time the user unlocks the phone
            // after a restart, until it's switched off. This lets background work (like a push notification
            // handler refreshing data) read the token while the phone is locked.
            // The stricter `…WhenUnlocked` would make reads fail in the background.
        ]

        SecItemAdd(query as CFDictionary, nil)
        // Saves the item. `as CFDictionary` converts the Swift dictionary to the C type the function takes.
        // `nil`: we don't need the created item back.
        // It returns a status code (OSStatus) that we ignore here. For debugging, you could check
        // `== errSecSuccess`. Saving almost never fails on a real device.
    }

    private static func read(_ key: String) -> String? {
    // Named `read`, not `get`: inside a computed property's braces, a leading `get` is parsed as the accessor keyword.
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: key,
            // The same three keys as when saving: this is how the Keychain finds the item.

            kSecReturnData: true,
            // "Give me the stored bytes back". Without it, the search only tells you whether the item exists.

            kSecMatchLimit: kSecMatchLimitOne,
            // Return a single item, not a list. There's only one anyway.
        ]

        var result: AnyObject?
        // An empty slot for the Keychain to put the found value in.
        // `var` because the function writes into it.

        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        // Searches the Keychain. `&result` passes the slot's address, so the function can fill it in (a C pattern).
        // It returns errSecSuccess (0) if found, or errSecItemNotFound if there's nothing saved.
        // `result as? Data`: the value comes back as a generic object, so cast it to Data.
        // If either step fails, return nil, meaning "no token".

        return String(data: data, encoding: .utf8)
        // Bytes → String, the reverse of `Data(value.utf8)` when saving.
    }

    private static func delete(_ key: String) {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: key,
            // Just enough to identify the item. No value is needed to delete it.
        ]
        SecItemDelete(query as CFDictionary)
        // Removes it. If it doesn't exist, this returns errSecItemNotFound, which is harmless and ignored.
    }
}
