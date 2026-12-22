//
//  ProfileView.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/21/26.
//

import SwiftUI
import SwiftData
import Charts

struct ProfileView: View{
    @Environment(LichessAuth.self) private var auth
    @Query(sort: \GameRecord.date) private var allGames: [GameRecord]
    let user: LichessUser
    
    private var stats: ProfileStats{
        makeProfileStats(from: allGames.filter{$0.userID == user.id})
    }
    
    var body: some View{
        let stats = self.stats
        NavigationStack{
            List{
                Section{
                    HStack{
                        InitialsAvatar(name: user.username)
                        VStack(alignment: .leading, spacing: 4){
                            Text(user.username).font(.title2.bold())
                            Text("\(stats.gamesFinished) finished of \(stats.gamesPlayed) games")
                            if stats.streakDays > 0 {Text("\(stats.streakDays)-day streak!")}
                            if let last = stats.lastPlayed {Text("Last Played \(last, style: .date)")}
                        }
                        .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section("Good Moves"){
                    if let rate = stats.overallCleanRate{
                        Text(rate, format: .percent.precision(.fractionLength(2))).font(.largeTitle)
                        Text("of \(stats.ratedMoves) rated moves were not out of scope.").font(.caption).foregroundStyle(.secondary)
                    }else{
                        Text("Please finish a game to see your stats.").foregroundStyle(.secondary)
                    }
                }
                if stats.form.count >= 2{
                    Section("Recent form (last \(formWindow) games"){
                        Chart(stats.form){ point in
                            LineMark(x: .value("Game", point.id), y: .value("Clean rate:", point.rate))
                            PointMark(x: .value("Game", point.id), y: .value("Clean rate", point.rate))
                        }
                        .chartYScale(domain: 0...1)
                        .chartYAxis{
                            AxisMarks{value in
                                AxisGridLine()
                                AxisValueLabel{ if let v = value.as(Double.self){Text(v, format: .percent)}}
                            }
                        }
                        .frame(height: 150)
                    }
                }
                if !stats.openings.isEmpty{
                    Section("By opening (weakest opening shown first)"){
                        ForEach(stats.openings){opening in
                            HStack{
                                Text(opening.id)
                                Spacer()
                                Text("\(opening.games) games").foregroundStyle(.secondary).font(.caption)
                                if let rate = opening.cleanRate{
                                    Text(rate, format: .percent)
                                }else{
                                    Text("-").foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                Section{Button("Sign Out"){Task{await auth.signOut()}}}
            }
            .navigationTitle("Profile")
        }
    }
struct InitialsAvatar: View{
    let name: String
        var body: some View{
            Text(String(name.prefix(2)).uppercased())
                .font(.title.bold())
                .frame(width: 64, height: 64)
                .background(Circle().fill())
        }
    }
}

