//
//  GameRecord.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/19/26.
//

import SwiftData
import Foundation

// Class to hold opening "games" played by user using SwiftData

@Model
final class GameRecord{
    var userID: String
    var date = Date()
    var side: String //white or black
    var openingName: String?
    var eco: String?
    var moves: [String] = []
    var isFinished = false
    var evals: [Int] = []
    var lans: [String] = [] //e2e4
    var currentFEN: String? = nil
    var endedAt: Date? = nil
    var ratingsRaw: [String] = []
    var isWhite: Bool{side == "white"}
    
    init(userID: String, side: PlayerSide){
        self.userID = userID
        self.side = (side == .white) ? "white" : "black"
        self.date = Date()
        self.moves = []
        self.isFinished = false
    }
    
    var sides: PlayerSide {side == "white" ? .white : .black}
    
    var openingFamily: String{
        guard let name = openingName, !name.isEmpty else {return "Unknown"}
        return name.components(separatedBy: ":").first?
            .trimmingCharacters(in: .whitespaces) ?? name
    }
    
    var variation: String?{
        guard let name = openingName,
              let part = name.components(separatedBy: ":").dropFirst().first else { return nil}
        return part.trimmingCharacters(in: .whitespaces)
    }
}
