//
//  GameSummaryView.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/21/26.
//

import SwiftUI

struct GameSummaryView: View{
    @Environment(\.dismiss) private var dismiss
    let game: GameRecord
    
    private var labels: [String]{
        ratings(evals: game.evals, userIsWhite: game.isWhite)
    }
    private var rows: [(ply: Int, san: String, rating: String)]{
        game.moves.enumerated().compactMap{i, san in
            let rating = i < labels.count ? labels[i] : ""
            return rating.isEmpty ? nil : (i + 1, san, rating)
        }
    }
    
    private var counts: [(label: String, count: Int)]{
        let order = ["Best", "Excellent", "Good", "Out of Scope", "Blunder", "Unrated"]
        let grouped = Dictionary(grouping: rows, by: \.rating)
        return order.compactMap{label in
            grouped[label].map {(label, $0.count)}
        }
    }
    var body: some View{
        List{
            Section{
                VStack(alignment: .leading, spacing: 4){
                    Text(game.openingName ?? "Unknown Opening").font(.headline)
                    HStack(spacing: 8){
                        Text(game.date, style: .date)
                        Text(game.isWhite ? "White" : "Black")
                        Text("\(game.moves.count) plies")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    Section("Summary"){
                        if counts.isEmpty{
                            Text("No rated moves in this game").foregroundStyle(.secondary)
                        }
                        ForEach(counts, id: \.label){item in
                            HStack{
                                Text(item.label).foregroundStyle(color(for: item.label))
                                Spacer()
                                Text("\(item.count)")
                            }
                        }
                    }
                    Section("Your Moves"){
                        ForEach(rows, id: \.ply){row in
                            HStack{
                                Text("\((row.ply + 1) / 2)\(row.ply % 2 == 1 ? "." : "...")\(row.san)")
                                Spacer()
                                Text(row.rating).foregroundStyle((color(for: row.rating)))
                            }
                        }
                    }
                }
                .navigationTitle(game.openingFamily)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar{
                    ToolbarItem(placement: .confirmationAction){
                        Button("Done"){dismiss()}
                    }
                }
                }
            }
        }
        private func color(for rating: String) -> Color{
            switch rating{
            case "Best": return .green
            case "Excellent": return . teal
            case "Good": return .primary
            case "Out of Scope": return .orange
            case "Blunder": return .red
            default: return .secondary
            }
        }
    }
