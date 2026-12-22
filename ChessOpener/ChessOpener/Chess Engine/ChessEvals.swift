//
//  ChessEvals.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/21/26.
//

let missingEval = 99_999

//Evaluation bar struct
struct EvalScore{
    var centipawns: Int?
    var mate: Int?
    var comparable: Int{
        if let mate {return mate > 0 ? 10_000 - mate : -10_000 - mate}
        return max(-9_000, min(9_000, centipawns ?? 0))
    }
    //Engines report, stored from White's POV
    func whitePOV(whiteToMove: Bool) -> Int {whiteToMove ? comparable : -comparable}
}
//SearchResult
struct SearchResult{
    let score: EvalScore
    let depth: Int
    let bestMove: String?
}

struct OpeningFamily: Identifiable{
    let id: String
    let games: [GameRecord]
}

//Move Ratings Enum
enum MoveRating: String{
    case best = "Best"
    case excellent = "Excellent"
    case good = "Good"
    case outOfScope = "Out of Scope"
    case unrated = "Unrated"
    case blunder = "Blunder"
}

//Rate Moves Function
func rateMove(loss: Int) -> MoveRating{
    switch loss{
    case ...10: return .best
    case ...30: return .excellent
    case ...70: return .good
    case ...300: return .outOfScope
    default: return .blunder
    }
}

//Rating Function
func ratings(evals: [Int], userIsWhite: Bool) -> [String]{
    guard evals.count > 1 else{ return [] }
    return(1..<evals.count).map{ p in
        guard (p % 2 == 1) == userIsWhite else {return ""}
        let before = evals[p - 1], after = evals[p]
        guard before != missingEval, after != missingEval else { return MoveRating.unrated.rawValue}
        let loss = max(0, userIsWhite ? before - after : after - before)
        return rateMove(loss: loss).rawValue
    }
}
