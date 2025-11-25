//
//  ContentView.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel: ChatListViewModel
    @Environment(\.scenePhase) private var scenePhase
    
    init() {
        _viewModel = StateObject(wrappedValue: AppContainer.shared.makeChatListViewModel())
    }
    
    var body: some View {
        ChatListView(viewModel: viewModel)
            .onAppear {
                // Connect socket on app launch
                SocketService.shared.connect()
            }
            .onChange(of: scenePhase) { oldPhase, newPhase in
                if newPhase == .background {
                    // Clear chats when app goes to background as per requirements
                    AppContainer.shared.chatRepository.clearChats()
                        .sink { _ in }
                        .cancel()
                }
            }
    }
}

#Preview {
    ContentView()
}
