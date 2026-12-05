//
//  KeychainHelper.swift
//  Mac Setup Buddy
//
//  Keychain storage for short-lived tokens.
//
//  Mac Setup Buddy no longer stores identity-provider passwords. Modern
//  Microsoft 365 / Okta sign-in uses SSO and tokens, so a saved password adds
//  risk without enabling anything. If a token has to be kept, it is stored as
//  this-device-only and is not synced or migrated to another Mac.
//

import Foundation
import Security

enum KeychainHelper {
    
    // Keychain service identifiers
    private static let tokenService = "com.sebastiansantos.mac-setup-buddy.token"
    private static let legacyCredentialService = "com.sebastiansantos.mac-setup-buddy.credentials"
    private static let legacyInternetServers = [
        "login.microsoftonline.com",
        "login.microsoft.com",
        "outlook.office365.com",
        "outlook.office.com",
        "cloud.druva.com"
    ]
    
    // MARK: - Tokens
    
    /// Save a token (for example an OAuth refresh token) for an account.
    /// - Returns: True if saved successfully
    @discardableResult
    static func saveToken(_ token: String, account: String, service: String? = nil) -> Bool {
        guard let tokenData = token.data(using: .utf8) else {
            print("[Keychain] Failed to encode token")
            return false
        }
        
        let serviceName = service ?? tokenService
        deleteToken(account: account, service: serviceName)
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: account,
            kSecValueData as String: tokenData,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        if status == errSecSuccess {
            print("[Keychain] Token saved for \(account)")
            return true
        }
        print("[Keychain] Failed to save token: \(status)")
        return false
    }
    
    /// Read a previously saved token.
    static func readToken(account: String, service: String? = nil) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service ?? tokenService,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    
    /// Delete a saved token.
    /// - Returns: True if deleted or not found
    @discardableResult
    static func deleteToken(account: String, service: String? = nil) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service ?? tokenService,
            kSecAttrAccount as String: account
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
    
    // MARK: - Legacy Cleanup
    
    /// Remove passwords saved by earlier versions of Mac Setup Buddy
    /// (generic item plus Microsoft/Druva internet passwords).
    @discardableResult
    static func removeLegacyStoredPasswords(for username: String) -> Bool {
        var allRemoved = true
        
        let genericQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: legacyCredentialService,
            kSecAttrAccount as String: username
        ]
        let genericStatus = SecItemDelete(genericQuery as CFDictionary)
        allRemoved = allRemoved && (genericStatus == errSecSuccess || genericStatus == errSecItemNotFound)
        
        for server in legacyInternetServers {
            let query: [String: Any] = [
                kSecClass as String: kSecClassInternetPassword,
                kSecAttrServer as String: server,
                kSecAttrAccount as String: username
            ]
            let status = SecItemDelete(query as CFDictionary)
            allRemoved = allRemoved && (status == errSecSuccess || status == errSecItemNotFound)
        }
        
        return allRemoved
    }
}
