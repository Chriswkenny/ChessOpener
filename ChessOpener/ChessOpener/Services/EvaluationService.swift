//
//  EvaluationService.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/21/26.
//

import ChessKitEngine
import Observation
import Foundation

//Derived from ChessKitEngine Package
@Observable
@MainActor
final class EvaluationService{
    init(){}
    private let engine = Engine(type: .stockfish)
    @ObservationIgnored private var listener: Task<Void, Never>?
    @ObservationIgnored private var isReady = false
    @ObservationIgnored private var readyWaiter: CheckedContinuation<Void, Never>?
    @ObservationIgnored private var searchWaiter: CheckedContinuation<SearchResult?, Never>?
    @ObservationIgnored private var bestInfo: (depth: Int, score: EvalScore)? = nil
    
    //Start Function
    func start() async{
        guard listener == nil else {return}
        await engine.set(loggingEnabled: true)
        await engine.start()
        
        guard let stream = await engine.responseStream else {return}
        listener = Task{[weak self] in
            for await response in stream {self?.handle(response)}
        }
        if !isReady{
            await withCheckedContinuation {(c: CheckedContinuation<Void, Never>) in readyWaiter = c}
        }
    }
    //newGame function
    func newGame() async{
        await abortSearch()
        await engine.send(command: .ucinewgame)
        await syncWithEngine()
    }
    //shutdown engine
    func shutdown() async{
        listener?.cancel()
        await engine.stop()
    }
    
    //abortSearch function
    func abortSearch() async{
        guard let waiter = searchWaiter else {return}
        searchWaiter = nil
        waiter.resume(returning: nil)
        await engine.send(command: .stop)
    }
    private var searchID: UUID?
    //Evaluate function
    func evaluate(fen: String, onlyMove: String? = nil, depth: Int = 12) async -> SearchResult?{
        guard isReady else {return nil}
        print("EVAL START")
        await abortSearch()
        bestInfo = nil
        let id = UUID()
        searchID = id
        return await withCheckedContinuation {(c: CheckedContinuation<SearchResult?, Never>) in
            searchWaiter = c
            Task{[engine] in
                await engine.send(command: .position(.fen(fen)))
                await engine.send(command: .go(searchmoves: onlyMove.map{[$0]}, depth: depth))
            }
            Task{[weak self] in
                try? await Task.sleep(for: .milliseconds(5000))
                guard let self, self.searchID == id else{ return }
                await self.abortSearch()
            }}
        }
        //MARK: EvaluationServices Private Functions
        //syncWithEngineFunction
        private func syncWithEngine() async{
            isReady = false
            await engine.send(command: .isready)
            if !isReady {await withCheckedContinuation{(c: CheckedContinuation<Void, Never>) in readyWaiter = c}
            }
        }
        private var discardNextBestMove = false
        
    //Function to handle computer moves
        private func handle(_ response: EngineResponse){
            if response == .readyok {
                isReady = true
                readyWaiter?.resume(); readyWaiter = nil
                return
            }
            let t = response.rawValue
                .replacingOccurrences(of: "<", with: "")
                .replacingOccurrences(of: ">", with: "")
                .split(separator: " ")
                .map(String.init)
            guard let kind = t.first else {return}
            if kind == "info"{
                guard !t.contains("lowerbound"), !t.contains("upperbound"),
                      let d = t.firstIndex(of: "depth"), d + 1 < t.count, let depth = number(t[d + 1]),
                      let s = t.firstIndex(of: "score"), s + 2 < t.count, let n = number(t[s + 2])
                        else{return}
                let score = (t[s + 1] == "mate") ? EvalScore(centipawns: nil, mate: n) : EvalScore(centipawns: n, mate: nil)
                if depth >= (bestInfo?.depth ?? 0){bestInfo = (depth, score)}
                #if DEBUG
                print("info parsed depth", depth, "score", n)
                #endif
            }
            if t.first == "bestmove"{
                if discardNextBestMove {discardNextBestMove = false; return}
                let move = t.count > 1 ? t[1] : nil
                let id = searchID
                Task{[weak self] in
                    try? await Task.sleep(for: .milliseconds(100))
                    guard let self, self.searchID == id else{return}
                    self.finishSearch(bestMove: move)
                }
            }
        }
    private func number(_ s: String) -> Int?{
        Int(s) ?? Double(s).map {Int($0.rounded())}
    }
        private func finishSearch(bestMove: String?){
            print("FINISH WAITING", searchWaiter != nil, "info", bestInfo?.depth ?? -1)
            guard let waiter = searchWaiter else {return}
            searchWaiter = nil
            if let info = bestInfo{
                waiter.resume(returning: SearchResult(score: info.score, depth: info.depth, bestMove: bestMove))
            }else{
                waiter.resume(returning: nil)
            }
        }
    }

