//
//  HomeView.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/5/26.
//
import SwiftUI

struct HomeView: View{
    @Environment(LichessAuth.self) private var auth
    let user: LichessUser
    
    var body: some View{
        NavigationStack{
            VStack(spacing: 10){
                Text("Signed in as \(user.username)!")
                    .bold()
                    .padding()
                NavigationLink("New Game!") { ChessGameView() }
                Spacer()
                Button("Sign Out"){
                    #if DEBUG
                    print("Button pressed")
                    #endif
                    Task{
                        await auth.signOut() }
                }
            }
            .navigationTitle("Home")
        }
    }
}

