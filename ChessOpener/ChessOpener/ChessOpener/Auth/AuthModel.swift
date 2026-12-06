//
//  AuthModel.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/5/26.
//
import Foundation

//Lichess User
struct LichessUser: Codable{
    let id: String
    let username: String
}

//Token Response
struct TokenResponse: Decodable{
    let accessToken: String
    let tokenType: String
    
    //enum
    enum CodingKeys: String, CodingKey{
        case accessToken = "access_token"
        case tokenType = "token_type"
    }
}
