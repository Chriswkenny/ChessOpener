//
//  FamilyGamesView.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/21/26.
//

import SwiftUI
import SwiftData

struct FamilyGamesView: View{
    @Environment(\.modelContext) private var context
    @Query(sort: \GameRecord.date, order: .reverse) private var allGames: [GameRecord]
    @State private var pendingDelete: GameRecord?
    
    let family: String
    let userID: String
    
    private var games: [GameRecord]{
        allGames.filter{$0.userID == userID && $0.openingFamily == family}
    }
    
    var body: some View{
        List{
            ForEach(games){game in
                NavigationLink{
                    GameSummaryView(game: game)
                }label:{
                    VStack(alignment: .leading, spacing: 4){
                        Text(game.variation ?? "Main Line").font(.headline)
                        HStack(spacing: 8){
                            Text(game.date, style: .date)
                            Text(game.isWhite ? "White" : "Black")
                            Text("\(game.moves.count) plies")
                            if !game.isFinished{Text("unfinished") }
                        }
                        .font(.caption)
                    }
                }
            }
            .onDelete{offsets in pendingDelete = offsets.first.map{games[$0]}}
        }
        .navigationTitle(family)
        .confirmationDialog("Delete this game?",
                            isPresented: Binding(get: {pendingDelete != nil},
                                                 set: {if !$0{pendingDelete = nil}}),
                            titleVisibility: .visible){
            Button("Delete", role: .destructive){
                if let game = pendingDelete{
                    context.delete(game)
                    try? context.save()
                }
                pendingDelete = nil
            }
        }
    }
}
