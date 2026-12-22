//
//  AuthError.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/5/26.
//

import Foundation

enum AuthError: LocalizedError{
    case badURL, missingCode, unauthorized
    case keychain
    case stateMismatch
    case server
    
    var errorDescription: String?{
        switch self{
        case .badURL: return "Could not find the sign-in URL."
        case .missingCode: return "No code returned from Lichess"
        case .unauthorized: return "Lichess session expired."
        case .keychain: return "Keychain error."
        case .stateMismatch: return "Responses did not match. Try again."
        case .server: return "Lichess returned an error."
        }
    }
}
