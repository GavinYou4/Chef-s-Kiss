//
//  AsyncButton.swift
//  HTR
//
//  Created by Gavin You on 2025-12-05.
//

import SwiftUI

struct AsyncButton<Label: View>: View {
    let action: () async -> Void
    let label: Label
    @State private var isPerformingAction = false
    
    init(action: @escaping () async -> Void, @ViewBuilder label: () -> Label) {
        self.action = action
        self.label = label()
    }
    var body: some View {
        Button {
            isPerformingAction = true
            Task {
                await action()
                isPerformingAction = false
            }
        } label: {
            label
        }
        .disabled(isPerformingAction)
    }
}
