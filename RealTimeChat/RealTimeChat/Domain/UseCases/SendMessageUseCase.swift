//
//  SendMessageUseCase.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation
import Combine

protocol SendMessageUseCaseProtocol {
    func execute(_ message: Message) -> AnyPublisher<Message, NetworkError>
}

final class SendMessageUseCase: SendMessageUseCaseProtocol {
    private let repository: ChatRepositoryProtocol
    
    init(repository: ChatRepositoryProtocol) {
        self.repository = repository
    }
    
    func execute(_ message: Message) -> AnyPublisher<Message, NetworkError> {
        repository.sendMessage(message)
    }
}

