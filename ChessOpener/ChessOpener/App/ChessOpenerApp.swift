//
//  ChessOpenerApp.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 11/3/26.
//

import SwiftUI
import SwiftData

@main
struct ChessOpenerApp: App {
    @State private var auth = LichessAuth()
    @State private var evaluation = EvaluationService()
    
    var body: some Scene {
        WindowGroup {
            MainView().environment(auth).environment(evaluation)
        }
        .modelContainer(for: GameRecord.self)
    }
}
