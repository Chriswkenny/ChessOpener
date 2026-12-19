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
    var id = UUID()
    var userID: String
    var data = Data()
    var side: String //white or black
    var openingName: String?
    var eco: String?
    var moves: [String] = []
    var isFinished = false
    
    init(userID: String, side: String){
        self.userID = userID
        self.side = side
    }
    
    var openingBranch: String{
        guard let name = openingName, !name.isEmpty else {return "Unknown"}
        return name.components(separatedBy: ":").first?
            .trimmingCharacters(in: .whitespaces) ?? name
    }
}
