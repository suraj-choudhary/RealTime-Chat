//
//  AppContainer.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation

final class AppContainer {
    static let shared = AppContainer()
    
    // MARK: - Services
    lazy var socketService: SocketServiceProtocol = SocketService.shared
    lazy var messageQueue: MessageQueueProtocol = MessageQueue.shared
    lazy var networkReachability: NetworkReachabilityServiceProtocol = NetworkReachabilityService.shared
    
    // MARK: - Repositories
    lazy var chatRepository: ChatRepositoryProtocol = ChatRepository(
        socketService: socketService,
        messageQueue: messageQueue,
        networkReachability: networkReachability
    )
    
    // MARK: - Use Cases
    lazy var fetchChatsUseCase: FetchChatsUseCaseProtocol = FetchChatsUseCase(
        repository: chatRepository
    )
    
    lazy var sendMessageUseCase: SendMessageUseCaseProtocol = SendMessageUseCase(
        repository: chatRepository
    )
    
    lazy var observeMessagesUseCase: ObserveMessagesUseCaseProtocol = ObserveMessagesUseCase(
        repository: chatRepository
    )
    
    // MARK: - View Models
    func makeChatListViewModel() -> ChatListViewModel {
        ChatListViewModel(
            fetchChatsUseCase: fetchChatsUseCase,
            sendMessageUseCase: sendMessageUseCase,
            observeMessagesUseCase: observeMessagesUseCase,
            repository: chatRepository
        )
    }
    
    private init() {}
}

