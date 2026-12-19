//
//  AuthConfig.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/2/26.
//

import Foundation

//Authorizatio Configuration
enum AuthConfig{
    static let host = "https://lichess.org"
    //Not entirely sure the clientID/redurectScheme are correct, considered placeholders for now
    static let clientID = "edu.monmouth.s1139346.MidFinal.ChessOpener"
    static let redirectScheme = "com.s1139346.chessopener"
    static let redirectURI = "\(redirectScheme)://login-callback" //attempting fix
    static let scopes: [String] = []
}
