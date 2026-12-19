//
//  Keychain.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/5/26.
//

import SwiftUI
import Foundation

//  Store/Save the Users tokens after sign in

enum Keychain{
    private static let service = "edu.monmouth.s1139346.MidFinal.ChessOpener" //not sure if appropriate
    private static let account = "accessToken"
    
    private static var baseQuery: [String: Any]{
            [kSecClass as String:
            kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account]
    }
    //save token
    static func save(_ token: String) throws{
        SecItemDelete(baseQuery as CFDictionary)
        var query = baseQuery
        query[kSecValueData as String] = Data(token.utf8)
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw AuthError.keychain }
    }
    //load
    static func load() -> String?{
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    //Delete
    static func deleteToken(){
        SecItemDelete(baseQuery as CFDictionary)
    }
}
