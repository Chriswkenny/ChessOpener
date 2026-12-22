//
//  MainView.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/5/26.
//
import SwiftUI

struct MainView: View{
    @Environment(LichessAuth.self) private var auth
    
    var body: some View{
        Group{
            if let user = auth.user { MainTabView(user: user) }
            else { SignInView() }
        }
        .task{ await auth.restoreSession() }
    }
}
