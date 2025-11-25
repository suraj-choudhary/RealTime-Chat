//
//  ChatListView.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import SwiftUI

struct ChatListView: View {
    @StateObject private var viewModel: ChatListViewModel
    @State private var selectedChat: Chat?
    @State private var messageText: String = ""
    @State private var showingChatDetail = false
    
    init(viewModel: ChatListViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                if viewModel.isLoading && viewModel.chats.isEmpty {
                    ProgressView("Loading chats...")
                } else if viewModel.chats.isEmpty {
                    EmptyStateView(
                        title: "No Chats Available",
                        message: "Start a new conversation to begin chatting",
                        icon: "message.fill"
                    )
                } else {
                    chatList
                }
            }
            .navigationTitle("Chats")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: {
                            viewModel.createNewChat()
                        }) {
                            Label("New Chat", systemImage: "plus.message")
                        }
                        
                        Button(role: .destructive, action: {
                            viewModel.clearAllChats()
                        }) {
                            Label("Clear All Chats", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .alert("Error", isPresented: $viewModel.showErrorAlert) {
                Button("OK", role: .cancel) {
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "An error occurred")
            }
            .overlay(alignment: .bottom) {
                if !viewModel.isConnected {
                    ConnectionStatusBar(isConnected: viewModel.isConnected)
                }
            }
        }
        .sheet(item: $selectedChat) { chat in
            ChatDetailView(chat: chat, viewModel: viewModel)
        }
    }
    
    private var chatList: some View {
        List {
            ForEach(viewModel.chats) { chat in
                ChatRowView(chat: chat)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedChat = chat
                        showingChatDetail = true
                    }
            }
        }
        .listStyle(.plain)
    }
}

struct ChatRowView: View {
    let chat: Chat
    
    var body: some View {
        HStack(spacing: 12) {
            // Avatar
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Image(systemName: "person.fill")
                    .foregroundColor(.blue)
                    .font(.system(size: 24))
            }
            
            // Chat Info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Bot \(String(chat.botId.prefix(8)))")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    if let timestamp = chat.lastMessageTimestamp {
                        Text(formatTimestamp(timestamp))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack {
                    Text(chat.lastMessage ?? "No messages yet")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    if chat.unreadCount > 0 {
                        Text("\(chat.unreadCount)")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue)
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }
    
    private func formatTimestamp(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text(title)
                .font(.title2)
                .fontWeight(.semibold)
            
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}

struct ConnectionStatusBar: View {
    let isConnected: Bool
    
    var body: some View {
        HStack {
            Image(systemName: "wifi.slash")
                .foregroundColor(.white)
            Text("No internet connection")
                .foregroundColor(.white)
                .font(.subheadline)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.red)
    }
}

#Preview {
    let repository = ChatRepository()
    let viewModel = ChatListViewModel(
        fetchChatsUseCase: FetchChatsUseCase(repository: repository),
        sendMessageUseCase: SendMessageUseCase(repository: repository),
        observeMessagesUseCase: ObserveMessagesUseCase(repository: repository),
        repository: repository
    )
    return ChatListView(viewModel: viewModel)
}

