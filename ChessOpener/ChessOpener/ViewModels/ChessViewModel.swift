//
//  ChessViewModel.swift
//  
//
//  Created by Christopher W. Kenny on 11/5/26.
//
import SwiftUI
import ChessboardKit
import ChessKit
import SwiftData

@MainActor
@Observable
final class ChessViewModel {
    
    //Views Being Rendered
    //private(set) learned from ChessKit package
    private(set) var moveHistory: [MoveRecord] = []
    private(set) var isThinking = false
    private(set) var openingName: String? //optional
    private(set) var side: PlayerSide = .white //default white, can choose black
    private(set) var evalBar: Int?
    private(set) var isSessionOver = false
    var statusMessage: String?
    var summaryGame: GameRecord?
    
    //Display chessboard using ChessboardKit model
    let boardModel = ChessboardModel(fen: ChessEngine.startFen, perspective: .white, colorScheme: .blue)
    
    //get user/eval bar
    var auth: LichessAuth? //user
    var evaluation: EvaluationService? //eval bar
    var modelContext: ModelContext?
    
    //Internal chess engine
    private let engine = ChessEngine()
    private var replyTask: Task<Void, Never>?
    private var currentGame: GameRecord?
    private var openingECO: String?
    private var evalHistory: [Int] = []
    private var lanHistory: [String] = []
    
    
    //MARK: Start Chess Game
    func startGame(as newSide: PlayerSide) {
        replyTask?.cancel() //Stop last games process
        finalizeGame(finished: false)
        side = newSide
        engine.reset()      //Reset board
        moveHistory = []
        evalHistory = []
        lanHistory = []
        openingName = nil
        openingECO = nil
        statusMessage = nil
        evalBar = nil
        isThinking = false   //computer to move verification
        isSessionOver = false
        summaryGame = nil
        
        boardModel.perspective = (newSide == .white) ? .white : .black
        //will be used to update board with user/computer moves
        //Idea gotten from documentation
        syncBoard()
        
        //If the user selects black, computer must make first move
        if newSide == .black {
            requestComputerMove()
        }
    }
    
    //MARK: User Inputs, Called from ChessboardKit's onMove property
    func userMoved(lan: String){
        guard !isThinking, !isSessionOver
            else{
                syncBoard()
                return
        }
        guard (engine.sidetoMove == .white) == (side == .white) else {
            syncBoard()
            return
        }
        guard let san = engine.applyUserMove(lan: lan) else{
            statusMessage = "Illegal Move. Try again!"
            syncBoard()
            return
        }
        statusMessage = nil
        record(san: san, lan: lan, isUser: true)
        syncBoard()
        if endIfAtLimit() {return}
        requestComputerMove()
    }
    
    //MARK: Async call to computer to respond to User's move
    private func requestComputerMove(){
        //Force stop of task if Lichess connection drops
        replyTask?.cancel()
        isThinking = true //computer "thinks" of what move to respond with
        let fen = engine.fen //current board position
        let ply = moveHistory.count
        let token = auth?.token
        
        replyTask = Task {[weak self] in
            guard let self else{ return }
            do {
                async let eval: Void = self.refreshEval(ply: ply, fen: fen)
                let service = LichessService(token: token)
                let result = try await service.nextMove(fen: fen)
                
                //A pause to give the user time to understand the move, Lichess responds instantly
                try await Task.sleep(for: .milliseconds(1000))
                
                //Ensure the board was not reset before making call
                try Task.checkCancellation()
                
                if let opening = result.opening {
                    self.openingName = opening.name
                    self.openingECO = opening.eco
                    self.syncOpeningToRecord()
                }
                guard let move = result.move
                    else{
                    //If user makes "incorrect move" in opening sequence
                    self.statusMessage = "Diverged Outside of Book Opening, Go Review!"
                    self.isThinking = false //computer wont respond
                    self.finishGame()
                    return
                }
                guard let appliedLan = self.engine.applyComputerMove(uci: move.uci, san: move.san)
                        else{
                    //If engine fails to find correct move in sequence
                    self.statusMessage = "Could not make move at \(move.san)"
                    self.isThinking = false
                    return
                }
                self.record(san: move.san, lan: appliedLan, isUser: false)
                self.syncBoard(lan: appliedLan)
                if self.endIfAtLimit(){return}
                
                self.isThinking = false
                await eval
                
                //evaluate the position
                await self.refreshEval(ply: self.moveHistory.count, fen: self.engine.fen)

            }catch is CancellationError{
                //If a new game is started while waiting for input
            }catch{
                self.statusMessage = error.localizedDescription
                self.isThinking = false
            }
        }
    }
//MARK: Other Functions
    //Pushes the user/computer moves to the board
    private func syncBoard(lan: String? = nil){
        boardModel.setFen(engine.fen, lan: lan)
    }
    
    //Evaluation bar implementation
    private func refreshEval(ply: Int, fen: String) async{
        if ply < evalHistory.count, evalHistory[ply] != missingEval{
            evalBar = evalHistory[ply]
            return
        }
        guard let evaluation else{
            print("REFRESH NO EVALUATION SERVICE")
            return
        }
        let result = await evaluation.evaluate(fen: fen)
        print("REFRESH GOT RESULT:", result != nil, "cancelled:", Task.isCancelled)
        guard let result, !Task.isCancelled else {return}
        let whiteToMove = fen.split(separator: " ").dropFirst().first == "w"
        let value = result.score.whitePOV(whiteToMove: whiteToMove)
        while evalHistory.count <= ply{evalHistory.append(missingEval)}
        evalHistory[ply] = value
        evalBar = value
        currentGame?.evals = evalHistory
    }
    
    //Resets Board
    func resetGame() {
        startGame(as: side)
    }
    
    //Displays the sequence of moves at the bottom of the board
    private func record(san: String, lan: String, isUser: Bool){
        moveHistory.append(MoveRecord(move: moveHistory.count + 1, san: san, isUser: isUser))
        lanHistory.append(lan)
        persist(san: san, lan: lan)
    }
    
    //Function to call after recording moves for both white/black
    private func persist(san: String, lan: String){
        guard let modelContext, let userID = auth?.user?.id else {return}
        if currentGame == nil{
            let game = GameRecord(userID: userID, side: side)
            modelContext.insert(game)
            currentGame = game
        }
        guard let game = currentGame else {return}
        game.moves.append(san)
        game.lans.append(lan)
        game.evals = evalHistory
        syncOpeningToRecord()
        
    }
    //Sync the saved game as board updates
    private func syncOpeningToRecord(){
        guard let game = currentGame else {return}
        if let openingName{ game.openingName = openingName}
        if let openingECO{ game.eco = openingECO}
        try? modelContext?.save()
    }
    
    //End if hit max move limit (30 moves)
    private let maxPlies = 30
    private func endIfAtLimit() -> Bool{
        guard moveHistory.count >= maxPlies else{return false}
        isSessionOver = true
        isThinking = false
        statusMessage = "Game complete, move limit hit."
        let ply = moveHistory.count, fen = engine.fen
        replyTask?.cancel()
        replyTask = Task{[weak self] in
            guard let self else { return }
            await self.refreshEval(ply: ply, fen: fen)
            self.finishGame()
        }
        return true
    }
    //leave game
    func leaveGame(){
        replyTask?.cancel()
        if let evaluation {Task {await evaluation.abortSearch()}}
    }
    
    //Finish Game function for button
    func finishGame(){
        finalizeGame(finished: true)
        isSessionOver = true
        isThinking = false
    }
    //FinzalizeGame
    private func finalizeGame(finished: Bool){
        guard let game = currentGame else {return}
        replyTask?.cancel()
        if let evaluation {Task {await evaluation.abortSearch()}}
        game.isFinished = finished
        game.endedAt = Date()
        game.evals = evalHistory
        game.ratingsRaw = ratings(evals: evalHistory, userIsWhite: side == .white)
        try? modelContext?.save()
        
        currentGame = nil
        if finished{summaryGame = game}
    }
}
  
   
  
