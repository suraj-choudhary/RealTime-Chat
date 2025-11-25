//
//  ChatRepositoryProtocol.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation
import Combine

protocol ChatRepositoryProtocol {
    func fetchChats() -> AnyPublisher<[Chat], NetworkError>
    func sendMessage(_ message: Message) -> AnyPublisher<Message, NetworkError>
    func observeMessages(for chatId: String) -> AnyPublisher<Message, NetworkError>
    func observeConnectionStatus() -> AnyPublisher<Bool, Never>
    func clearChats() -> AnyPublisher<Void, Never>
}

