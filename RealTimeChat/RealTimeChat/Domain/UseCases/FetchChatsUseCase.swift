//
//  FetchChatsUseCase.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation
import Combine

protocol FetchChatsUseCaseProtocol {
    func execute() -> AnyPublisher<[Chat], NetworkError>
}

final class FetchChatsUseCase: FetchChatsUseCaseProtocol {
    private let repository: ChatRepositoryProtocol
    
    init(repository: ChatRepositoryProtocol) {
        self.repository = repository
    }
    
    func execute() -> AnyPublisher<[Chat], NetworkError> {
        repository.fetchChats()
    }
}

