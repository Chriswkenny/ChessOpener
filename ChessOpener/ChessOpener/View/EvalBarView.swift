//
//  EvalBarView.swift
//  ChessOpener
//
//  Created by Christopher W. Kenny on 12/21/26.
//

import SwiftUI

struct EvalBarView: View{
    let value: Int?
    var flipped = false
    
    private var whiteShare: Double{
        guard let value else {return 0.5}
        return 1/(1 + exp(-Double(value) / 400))
    }
    private var label: String{
        guard let v = value else {return "-"}
        if abs(v) > 9_000 {return "M\(v > 0 ? 10_000 - v : 10_000 + v)"}
        return String(format: "%.1f", Double(v) / 100)
    }
    
    var body: some View{
        VStack(spacing: 4){
            GeometryReader{ geo in
                let whiteWidth = geo.size.width * whiteShare
                HStack(spacing: 0){
                    if flipped{
                        Rectangle().fill(.black)
                        Rectangle().fill(.white).frame(width: whiteWidth)
                    }else{
                        Rectangle().fill(.white).frame(width: whiteWidth)
                        Rectangle().fill(.black)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 20)
            .clipShape(RoundedRectangle(cornerRadius: 2))
            .overlay(RoundedRectangle(cornerRadius: 2).stroke(.gray, lineWidth: 1))
            .overlay(Rectangle().fill(.gray.opacity(0.6)).frame(width: 1))
            .animation(.easeInOut(duration: 0.5), value: whiteShare)
            
            Text(label).font(.caption).frame(width: 40)
        }
    }
}
