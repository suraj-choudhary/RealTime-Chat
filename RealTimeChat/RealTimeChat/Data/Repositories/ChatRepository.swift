//
//  ChatRepository.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation
import Combine

final class ChatRepository: ChatRepositoryProtocol {
    private let socketService: SocketServiceProtocol
    private let messageQueue: MessageQueueProtocol
    private let networkReachability: NetworkReachabilityServiceProtocol
    private var chats: [Chat] = []
    private let chatsSubject = CurrentValueSubject<[Chat], NetworkError>([])
    private var cancellables = Set<AnyCancellable>()
    private let chatLock = NSLock()
    
    init(
        socketService: SocketServiceProtocol = SocketService.shared,
        messageQueue: MessageQueueProtocol = MessageQueue.shared,
        networkReachability: NetworkReachabilityServiceProtocol = NetworkReachabilityService.shared
    ) {
        self.socketService = socketService
        self.messageQueue = messageQueue
        self.networkReachability = networkReachability
        
        setupObservers()
    }
    
    private func setupObservers() {
        // Retry queued messages when connection is restored
        networkReachability.isConnected
            .removeDuplicates()
            .sink { [weak self] isConnected in
                if isConnected {
                    self?.retryQueuedMessages()
                }
            }
            .store(in: &cancellables)
        
        // Connect socket when online
        networkReachability.isConnected
            .sink { [weak self] isConnected in
                if isConnected {
                    self?.socketService.connect()
                } else {
                    self?.socketService.disconnect()
                }
            }
            .store(in: &cancellables)
    }
    
    func fetchChats() -> AnyPublisher<[Chat], NetworkError> {
        // Simulate fetching chats - in production, fetch from server
        return Just(chats)
            .setFailureType(to: NetworkError.self)
            .eraseToAnyPublisher()
    }
    
    func sendMessage(_ message: Message) -> AnyPublisher<Message, NetworkError> {
        // Update local state immediately
        updateLocalChat(with: message)
        
        return socketService.sendMessage(message)
            .handleEvents(receiveOutput: { [weak self] sentMessage in
                self?.updateMessageStatus(messageId: sentMessage.id, status: .sent)
            }, receiveCompletion: { [weak self] completion in
                if case .failure = completion {
                    // Queue message for retry
                    var failedMessage = message
                    failedMessage.status = .failed
                    self?.messageQueue.enqueue(failedMessage)
                    self?.updateMessageStatus(messageId: message.id, status: .failed)
                }
            })
            .eraseToAnyPublisher()
    }
    
    func observeMessages(for chatId: String) -> AnyPublisher<Message, NetworkError> {
        return socketService.observeMessages(for: chatId)
            .handleEvents(receiveOutput: { [weak self] message in
                self?.updateLocalChat(with: message)
            })
            .eraseToAnyPublisher()
    }
    
    func observeConnectionStatus() -> AnyPublisher<Bool, Never> {
        return socketService.connectionStatus
    }
    
    func clearChats() -> AnyPublisher<Void, Never> {
        chatLock.lock()
        chats.removeAll()
        chatsSubject.send([])
        chatLock.unlock()
        return Just(()).eraseToAnyPublisher()
    }
    
    // MARK: - Private Helpers
    
    private func updateLocalChat(with message: Message) {
        chatLock.lock()
        defer { chatLock.unlock() }
        
        if let index = chats.firstIndex(where: { $0.id == message.chatId }) {
            chats[index].addMessage(message)
        } else {
            // Create new chat if it doesn't exist
            var newChat = Chat(botId: message.chatId)
            newChat.addMessage(message)
            chats.append(newChat)
        }
        
        chatsSubject.send(chats)
    }
    
    private func updateMessageStatus(messageId: String, status: Message.MessageStatus) {
        chatLock.lock()
        defer { chatLock.unlock() }
        
        for index in chats.indices {
            if chats[index].messages.contains(where: { $0.id == messageId }) {
                chats[index].updateMessageStatus(messageId, status: status)
                chatsSubject.send(chats)
                break
            }
        }
    }
    
    private func retryQueuedMessages() {
        let queuedMessages = messageQueue.dequeueAll()
        
        for message in queuedMessages {
            socketService.sendMessage(message)
                .sink(
                    receiveCompletion: { [weak self] completion in
                        if case .failure = completion {
                            // Re-queue if still failing
                            self?.messageQueue.enqueue(message)
                        }
                    },
                    receiveValue: { [weak self] sentMessage in
                        self?.updateMessageStatus(messageId: sentMessage.id, status: .sent)
                    }
                )
                .store(in: &cancellables)
        }
    }
}

