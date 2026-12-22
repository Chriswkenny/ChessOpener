//
//  ProfileModel.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/21/26.
//

import Foundation

    let formWindow = 10 //Rolling window of Games Listed
    let minGamesForRate = 1

//User's Profile
struct ProfileStats{
    let gamesPlayed: Int
    let gamesFinished: Int
    let lastPlayed: Date?
    let overallCleanRate: Double?
    let ratedMoves: Int
    let form: [FormPoint]
    let openings: [OpeningStat]
    let streakDays: Int
}

//Chess Opening Variables
struct OpeningStat: Identifiable{
    let id: String
    let games: Int
    let rated: Int
    let clean: Int
    var cleanRate: Double?{(games >= minGamesForRate && rated > 0) ? Double(clean) / Double(rated) : nil}
}
//clean up the opening data
struct FormPoint: Identifiable{
    let id: Int
    let rate: Double
}

private func counts(for game: GameRecord) -> (rated: Int, clean: Int){
    let labels = ratings(evals: game.evals, userIsWhite: game.side == "white")
    let rated = labels.filter { !$0.isEmpty && $0 != MoveRating.unrated.rawValue}
    return(rated.count, rated.filter {$0 != MoveRating.outOfScope.rawValue && $0 != MoveRating.blunder.rawValue}.count)
}

func makeProfileStats(from games: [GameRecord], now: Date = Date()) -> ProfileStats{
    let finished = games.filter(\.isFinished).sorted{$0.date < $1.date}
    let perGame = finished.map{($0, counts(for: $0))}
    let totalRated = perGame.reduce(0) {$0 + $1.1.rated}
    let totalClean = perGame.reduce(0) {$0 + $1.1.clean}
    
    let form: [FormPoint] = perGame.indices.compactMap{i in
        let window = perGame[max(0, i - formWindow + 1)...i]
        let rated = window.reduce(0) {$0 + $1.1.rated}
        guard rated > 0 else {return nil}
        let clean = window.reduce(0) {$0 + $1.1.clean}
        return FormPoint(id: i + 1, rate: Double(clean) / Double(rated))
    }
    let openings = Dictionary(grouping: perGame, by: {$0.0.openingFamily}).map{family, items in
        OpeningStat(id: family, games: items.count,
            rated: items.reduce(0){$0 + $1.1.rated},
            clean: items.reduce(0) {$0 + $1.1.clean})
    }
    //Sort openings by Opening Name
        .sorted{
            switch($0.cleanRate, $1.cleanRate){
            case let(a?, b?): return a < b
            case(_?, nil): return true
            case(nil, _?): return false
            default: return $0.games > $1.games
            }
        }
    return ProfileStats(
        gamesPlayed: games.count,
        gamesFinished: finished.count,
        lastPlayed: games.map{ $0.endedAt ?? $0.date}.max(),
        overallCleanRate: totalRated > 0 ? Double(totalClean) / Double(totalRated) : nil,
        ratedMoves: totalRated,
        form: form,
        openings: openings,
        streakDays: streakDays(dates: games.map{$0.endedAt ?? $0.date}, today: now)
    )
}
func streakDays(dates: [Date], calendar: Calendar = .current, today: Date = Date()) -> Int{
    let days = Set(dates.map{calendar.startOfDay(for: $0) })
    var day = calendar.startOfDay(for: today)
    if !days.contains(day){
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else {return 0}
        day = yesterday
    }
    var count = 0
    while days.contains(day){
        count += 1
        guard let previous = calendar.date(byAdding: .day, value: -1, to: day)else{ break }
        day = previous
    }
    return count
}
