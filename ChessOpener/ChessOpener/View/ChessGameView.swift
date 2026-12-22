//
//  ChessBoard.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 11/3/26.
//

import ChessboardKit
import SwiftUI
import SwiftData
import Foundation

struct ChessGameView: View{
    //Create instance of game for ViewModel
    @State private var vm = ChessViewModel()
    @State private var hasStarted = false
    @Environment(LichessAuth.self) private var auth
    @Environment(EvaluationService.self) private var evaluation
    @Environment(\.modelContext) private var context
    
    var body: some View{
        VStack(spacing: 12){
            //Displays opening being played, starts with 'Your Move!'
            Text(vm.openingName ?? "Your Move!")
                .font(.title.bold())
                .multilineTextAlignment(.center)
                .background(Rectangle().fill(Color(red: 0.6, green: 0.8, blue: 1.0)))
            //EvalBar
            EvalBarView(value: vm.evalBar, flipped: vm.side == .black).padding(.horizontal)
            
            ZStack{
                ProgressView("Computer thinking").opacity(vm.isThinking ? 1 : 0)
                if let msg = vm.statusMessage, !vm.isThinking{
                    Text(msg)
                        .font(.callout)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(height: 44)
                //MARK: The Chessboard
                Chessboard(chessboardModel: vm.boardModel)
                    .onMove {move, isLegal, from, to, lan, promotionPiece in
                        guard isLegal else {return}
                        vm.userMoved(lan: lan)
                    }
                    .aspectRatio(1, contentMode: .fit)
            .layoutPriority(1)
            .padding(.horizontal)
            
            MoveListView(moves: vm.moveHistory)
            
            //Allow user to pick side (white or black) to start a new 'game'
            HStack{
                Button("Play White"){
                    vm.startGame(as: .white)
                }
                Button("Play Black"){
                    vm.startGame(as: .black)
                }
            }
            .buttonStyle(.bordered) //HStack
            
            HStack{
                Button("Reset Board"){
                    vm.resetGame()
                } .buttonStyle(.borderedProminent)
                Button("Finish Game"){
                    vm.finishGame()
                }.disabled(vm.moveHistory.isEmpty || vm.isSessionOver).buttonStyle(.borderedProminent)
            }
            Spacer(minLength: 0)
        }//VStack
        .padding(.vertical)
        .navigationTitle("Practice")
        .task{
            guard !hasStarted else{ return }
            hasStarted = true
            vm.auth = auth
            vm.modelContext = context
            vm.evaluation = evaluation
            await evaluation.start()
            vm.startGame(as: .white)
        }
        .onDisappear{vm.leaveGame()}.sheet(item: $vm.summaryGame){game in
            NavigationStack {GameSummaryView(game: game)}}
    }
    
    
    //MARK: Move List
    struct MoveListView: View{
        let moves: [MoveRecord]
        
        var body: some View {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false){
                    HStack(spacing:10){
                        ForEach(moves) {m in
                            HStack(spacing: 5){
                                if m.isWhiteMove {
                                    Text("\(m.moveNumber).")
                                }
                                Text(m.san).bold(m.isUser)
                            }
                            .id(m.id)
                        }
                    }
                    .padding(.horizontal)
                }
                //scroll list to newest move
                .onChange(of: moves.count){
                    if let last = moves.last {
                        withAnimation {proxy.scrollTo(last.id, anchor: .trailing)}
                    }
                }
            }
        }
    }
}
