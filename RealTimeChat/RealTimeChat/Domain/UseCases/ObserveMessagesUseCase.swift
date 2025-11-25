//
//  ObserveMessagesUseCase.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation
import Combine

protocol ObserveMessagesUseCaseProtocol {
    func execute(for chatId: String) -> AnyPublisher<Message, NetworkError>
}

final class ObserveMessagesUseCase: ObserveMessagesUseCaseProtocol {
    private let repository: ChatRepositoryProtocol
    
    init(repository: ChatRepositoryProtocol) {
        self.repository = repository
    }
    
    func execute(for chatId: String) -> AnyPublisher<Message, NetworkError> {
        repository.observeMessages(for: chatId)
    }
}

