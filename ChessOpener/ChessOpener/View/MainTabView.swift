//
//  MainTabView.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/21/26.
//
import SwiftUI

struct MainTabView: View{
    let user: LichessUser
    var body: some View{
        TabView{
            PracticeView(user: user)
                .tabItem{Label("Practice", systemImage: "checkerboard.rectangle")}
            ProfileView(user: user)
                .tabItem{Label("Profile", systemImage: "person")}
        }
    }
}
