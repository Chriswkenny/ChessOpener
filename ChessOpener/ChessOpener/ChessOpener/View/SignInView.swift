//
//  SignInView.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/5/26.
//

import SwiftUI
import Foundation
import AuthenticationServices

struct SignInView: View{
    @Environment(LichessAuth.self) private var auth
    @Environment(\.webAuthenticationSession) private var webAuthSession
    
    var body: some View{
        VStack(spacing: 10){
            Text("Chess Opener!").font(.largeTitle.bold())
            
            Button("Sign in with Lichess!"){
                Task{
                    await auth.signIn{url, scheme in
                        try await webAuthSession.authenticate(using: url, callbackURLScheme: scheme)
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(auth.isSigningIn)
            
            if auth.isSigningIn { ProgressView() }
        }
    }
}
