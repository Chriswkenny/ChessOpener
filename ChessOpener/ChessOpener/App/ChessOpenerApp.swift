//
//  ChessOpenerApp.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 11/3/26.
//

import SwiftUI

@main
struct ChessOpenerApp: App {
    @State private var auth = LichessAuth()
    
    var body: some Scene {
        WindowGroup {
            MainView().environment(auth)
        }
    }
}
