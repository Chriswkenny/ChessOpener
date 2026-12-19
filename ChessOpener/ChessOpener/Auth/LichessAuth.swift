//
//  LichessAuth.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/2/26.
//

import Foundation
import CryptoKit
import Security
import AuthenticationServices

@MainActor
@Observable
final class LichessAuth{
    private(set) var user: LichessUser?
    private(set) var isSigningIn = false
    var errorMessage: String?
    
    //Token
    var token: String? {Keychain.load()}//set token to Lichess account sign in, was environmental variable prior
    
    //Create session based off User's Lichess Account
    func restoreSession() async{
        guard user == nil, let token
            else{ return }
        do{
            user = try await fetchAccount(token: token)
        }catch AuthError.unauthorized{
            await signOut()
        }catch{ //Fufill enclosing catch is not exhaustive error
            print("Unexpected Error. \(error.localizedDescription)")
        }
    }
    //MARK: Sign in Function
    func signIn(authenticate: (URL, String) async throws -> URL) async{
        //already considered signed out as initially set to false
        guard !isSigningIn else {return}
        isSigningIn = true
        errorMessage = nil
        defer {isSigningIn = false}
        
        do{
            //Create local variables for logging in user
            let verifier = try Self.randomURLSafeString()
            let challenge = Self.challenge(for: verifier)
            let state = try Self.randomURLSafeString(byteCount: 16)
            //Authorize URL
            guard let authURL = authorizationURL(challenge: challenge, state: state) else {throw AuthError.badURL}
            //Create callback from Lichess to assign to user
            let callback = try await authenticate(authURL, AuthConfig.redirectScheme)
            let code = try authorizationCode(from: callback, expectedState: state)
            let response = try await exchange(code: code, verifier: verifier)
            try Keychain.save(response.accessToken)
            user = try await fetchAccount(token: response.accessToken)
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin{ //AuthenticationServices
            
        }catch{
            errorMessage = error.localizedDescription
        }
    }
    
    //MARK: Sign out Function
    func signOut() async{
        let oldToken = token
        signOutLocally()
        
        if let oldToken{
            var request = URLRequest(url: URL(string: "\(AuthConfig.host)/api/token")!)
            request.httpMethod = "DELETE"
            request.setValue("Bearer \(oldToken)", forHTTPHeaderField: "Authorization")
            _ = try? await URLSession.shared.data(for: request) //Got this from api-demo for Lichess-org button implementation
        }
    }
    
    func signOutLocally(){
        Keychain.deleteToken()
        user = nil
        isSigningIn = false
        errorMessage = nil
    }
    
//MARK: PKCE Helpers
//based off implementing Security from IOS Documentation
    static func randomURLSafeString(byteCount: Int = 32) throws -> String{
        var bytes = [UInt8](repeating: 0, count: byteCount)
        guard SecRandomCopyBytes(kSecRandomDefault, byteCount, &bytes) == errSecSuccess
                else{
            throw AuthError.badURL
        }
        return base64URL(Data(bytes))
    }
    private static func base64URL(_ data: Data) -> String{
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
    //Function to verify (uses CryptoKit)
    static func challenge(for verifier: String) -> String{
        base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))
    }
    
//MARK: I THINK THE ERROR IS IN FETCHACCOUNT
//MARK: private functions
    //fetch account function, set to authorize user
    private func fetchAccount(token: String) async throws -> LichessUser{
        var request = URLRequest(url: URL(string: "\(AuthConfig.host)/api/account")!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        //response currently returns a 404 (tested with print statement)
        //error handling, example from lichess-org/api-demo
        if let http = response as? HTTPURLResponse{
            if http.statusCode == 401 {throw AuthError.unauthorized}
            if http.statusCode == 404 {
                throw AuthError.badURL
            }
            if http.statusCode != 200 {throw AuthError.missingCode}
        }
        return try JSONDecoder().decode(LichessUser.self, from: data)
    }
    //Authorize URL function
    private func authorizationURL(challenge: String, state: String) -> URL?{
        var components = URLComponents(string: "\(AuthConfig.host)/oauth")
        var items = [
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "client_id", value: AuthConfig.clientID),
            URLQueryItem(name: "redirect_uri", value: AuthConfig.redirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"), //Supported by PKCE
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "state", value: state)
        ]
        //Add query to scopes
        if !AuthConfig.scopes.isEmpty{
            items.append(URLQueryItem(name: "scope", value: AuthConfig.scopes.joined(separator: " ")))
        }
        components?.queryItems = items
        return components?.url
    }
    
    //Verify authorization code function
    private func authorizationCode(from callback: URL, expectedState: String) throws -> String{
        let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? [] //Either callback to code or search array
        func value(_ name: String) -> String? { items.first{$0.name == name}?.value}
        guard value("state") == expectedState else { throw AuthError.stateMismatch }
        guard let code = value("code") else { throw AuthError.missingCode }
        return code
    }
    
    //function to exchange code/verifier to a token
    private func exchange(code: String, verifier: String) async throws -> TokenResponse{
        var components = URLComponents()
        components.queryItems = [
            URLQueryItem(name: "grant_type", value: "authorization_code"),
            URLQueryItem(name: "code", value: code),
            URLQueryItem(name: "code_verifier", value: verifier),
            URLQueryItem(name: "redirect_uri", value: AuthConfig.redirectURI),
            URLQueryItem(name: "client_id", value: AuthConfig.clientID)
        ]
        var request = URLRequest(url: URL(string: "\(AuthConfig.host)/api/token")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject:
            ["grant_type": "authorization_code",
             "code": code,
             "code_verifier": verifier,
             "redirect_uri": AuthConfig.redirectURI,
             "client_id": AuthConfig.clientID
            ])
        let(data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse{
            print("exchange status:", http.statusCode)
            if http.statusCode != 200 {print("exchange body:", String(data: data, encoding: .utf8) ?? "")}}
        return try JSONDecoder().decode(TokenResponse.self, from: data)

    }
}

