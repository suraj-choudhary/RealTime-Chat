//
//  ChatListViewModel.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation
import Combine
import SwiftUI

final class ChatListViewModel: ObservableObject {
    @Published var chats: [Chat] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var isConnected: Bool = false
    @Published var showErrorAlert: Bool = false
    
    private let fetchChatsUseCase: FetchChatsUseCaseProtocol
    private let sendMessageUseCase: SendMessageUseCaseProtocol
    private let observeMessagesUseCase: ObserveMessagesUseCaseProtocol
    private let repository: ChatRepositoryProtocol
    private var cancellables = Set<AnyCancellable>()
    
    init(
        fetchChatsUseCase: FetchChatsUseCaseProtocol,
        sendMessageUseCase: SendMessageUseCaseProtocol,
        observeMessagesUseCase: ObserveMessagesUseCaseProtocol,
        repository: ChatRepositoryProtocol
    ) {
        self.fetchChatsUseCase = fetchChatsUseCase
        self.sendMessageUseCase = sendMessageUseCase
        self.observeMessagesUseCase = observeMessagesUseCase
        self.repository = repository
        
        setupObservers()
        loadChats()
    }
    
    private func setupObservers() {
        // Observe connection status
        repository.observeConnectionStatus()
            .receive(on: DispatchQueue.main)
            .assign(to: &$isConnected)
        
        // Observe messages for all chats - will be updated when chats change
        $chats
            .flatMap { chats in
                Publishers.MergeMany(chats.map { chat in
                    self.observeMessagesUseCase.execute(for: chat.id)
                        .catch { _ in Empty<Message, Never>() }
                })
            }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                self?.handleNewMessage(message)
            }
            .store(in: &cancellables)
    }
    
    func loadChats() {
        isLoading = true
        errorMessage = nil
        
        fetchChatsUseCase.execute()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.errorDescription
                        self?.showErrorAlert = true
                    }
                },
                receiveValue: { [weak self] chats in
                    self?.chats = chats.sorted { $0.lastMessageTimestamp ?? Date.distantPast > $1.lastMessageTimestamp ?? Date.distantPast }
                }
            )
            .store(in: &cancellables)
    }
    
    func sendMessage(text: String, to chatId: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        let message = Message(text: text, chatId: chatId)
        
        sendMessageUseCase.execute(message)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.errorDescription
                        self?.showErrorAlert = true
                    }
                },
                receiveValue: { [weak self] _ in
                    // Message sent successfully
                    self?.loadChats()
                }
            )
            .store(in: &cancellables)
    }
    
    func createNewChat() {
        let newChat = Chat(botId: UUID().uuidString)
        chats.insert(newChat, at: 0)
    }
    
    func clearAllChats() {
        repository.clearChats()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.chats = []
            }
            .store(in: &cancellables)
    }
    
    private func handleNewMessage(_ message: Message) {
        if let index = chats.firstIndex(where: { $0.id == message.chatId }) {
            chats[index].addMessage(message)
            chats = chats.sorted { $0.lastMessageTimestamp ?? Date.distantPast > $1.lastMessageTimestamp ?? Date.distantPast }
        } else {
            // New chat
            var newChat = Chat(botId: message.chatId)
            newChat.addMessage(message)
            chats.insert(newChat, at: 0)
        }
    }
    
    var hasChats: Bool {
        !chats.isEmpty
    }
}

