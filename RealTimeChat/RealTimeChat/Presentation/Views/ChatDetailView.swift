//
//  ChatDetailView.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import SwiftUI

struct ChatDetailView: View {
    let chat: Chat
    @ObservedObject var viewModel: ChatListViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var messageText: String = ""
    @State private var messages: [Message] = []
    
    var chatMessages: [Message] {
        if let currentChat = viewModel.chats.first(where: { $0.id == chat.id }) {
            return currentChat.messages
        }
        return messages
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Messages List
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(chatMessages) { message in
                            MessageBubbleView(message: message)
                                .id(message.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: chatMessages.count) { _, _ in
                    if let lastMessage = chatMessages.last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }
            
            // Message Input
            MessageInputView(
                text: $messageText,
                onSend: {
                    sendMessage()
                }
            )
        }
        .navigationTitle("Bot \(String(chat.botId.prefix(8)))")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            messages = chat.messages
            markAsRead()
        }
        .onChange(of: viewModel.chats) { _, newChats in
            if let updatedChat = newChats.first(where: { $0.id == chat.id }) {
                messages = updatedChat.messages
                markAsRead()
            }
        }
    }
    
    private func sendMessage() {
        guard !messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        // Send message through WebSocket - bot responses will come from the server
        viewModel.sendMessage(text: messageText, to: chat.id)
        messageText = ""
        
        // Bot responses will be received through WebSocket via observeMessages
        // No local simulation needed - responses come from PieHost WebSocket server
    }
    
    private func markAsRead() {
        if let index = viewModel.chats.firstIndex(where: { $0.id == chat.id }) {
            viewModel.chats[index].markAsRead()
        }
    }
}

struct MessageBubbleView: View {
    let message: Message
    
    var isFromUser: Bool {
        message.senderId == "user"
    }
    
    var body: some View {
        HStack {
            if isFromUser {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: isFromUser ? .trailing : .leading, spacing: 4) {
                Text(message.text)
                    .font(.body)
                    .foregroundColor(isFromUser ? .white : .primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(isFromUser ? Color.blue : Color.gray.opacity(0.2))
                    .cornerRadius(16)
                
                HStack(spacing: 4) {
                    Text(formatTimestamp(message.timestamp))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    if isFromUser {
                        statusIcon
                    }
                }
            }
            
            if !isFromUser {
                Spacer(minLength: 60)
            }
        }
    }
    
    @ViewBuilder
    private var statusIcon: some View {
        switch message.status {
        case .sending:
            ProgressView()
                .scaleEffect(0.7)
        case .sent:
            Image(systemName: "checkmark")
                .font(.caption2)
                .foregroundColor(.secondary)
        case .failed:
            Image(systemName: "exclamationmark.circle.fill")
                .font(.caption2)
                .foregroundColor(.red)
        case .delivered:
            Image(systemName: "checkmark")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
    
    private func formatTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct MessageInputView: View {
    @Binding var text: String
    let onSend: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            TextField("Type a message...", text: $text, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...5)
                .onSubmit {
                    if !text.isEmpty {
                        onSend()
                    }
                }
            
            Button(action: onSend) {
                Image(systemName: "paperplane.fill")
                    .foregroundColor(.white)
                    .padding(10)
                    .background(text.isEmpty ? Color.gray : Color.blue)
                    .clipShape(Circle())
            }
            .disabled(text.isEmpty)
        }
        .padding()
        .background(Color(.systemBackground))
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
    let chat = Chat(botId: "bot-123")
    return NavigationStack {
        ChatDetailView(chat: chat, viewModel: viewModel)
    }
}

