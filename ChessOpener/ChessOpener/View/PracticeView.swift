//
//  HomeView.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/5/26.
//
import SwiftUI
import SwiftData

struct PracticeView: View{
    @Environment(LichessAuth.self) private var auth
    @Query(sort: \GameRecord.date, order: .reverse) private var allGames: [GameRecord]
    let user: LichessUser
    
    private var families: [OpeningFamily]{
        let mine = allGames.filter{$0.userID == user.id}
        let grouped = Dictionary(grouping: mine, by: {$0.openingFamily})
        return grouped
            .map{OpeningFamily(id: $0.key, games: $0.value)}
            .sorted{a, b in
                if a.games.count != b.games.count{return a.games.count > b.games.count}
                return a.id < b.id
            }
    }
    var body: some View{
        NavigationStack{
            List{
                VStack(spacing: 10){
                    Text("Signed in as \(user.username)!")
                        .bold()
                        .padding()
                }
                ForEach(families){family in
                    NavigationLink{
                        FamilyGamesView(family: family.id, userID: user.id)
                    }label: {
                        HStack{
                            Text(family.id)
                            Spacer()
                            Text("\(family.games.count)").foregroundStyle(.secondary)
                        }
                    }}
                NavigationLink("New Game!") { ChessGameView() }
                .navigationTitle("Home")
            }
        }
    }
}

