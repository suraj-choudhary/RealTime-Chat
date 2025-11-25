//
//  SocketService.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation
import Combine
import Channels

protocol SocketServiceProtocol {
    var connectionStatus: AnyPublisher<Bool, Never> { get }
    func connect()
    func disconnect()
    func sendMessage(_ message: Message) -> AnyPublisher<Message, NetworkError>
    func observeMessages(for chatId: String) -> AnyPublisher<Message, NetworkError>
    func subscribeToChat(chatId: String)
}

final class SocketService: SocketServiceProtocol {
    static let shared = SocketService()
    
    // PieSocket Configuration
    private let clusterId = "demo" // Replace with your cluster ID from PieHost dashboard
    private let apiKey = "d70b81962e5b261de477fc2fbdc31c5b12edbddf" // Your API key
    
    private let connectionStatusSubject = CurrentValueSubject<Bool, Never>(false)
    private let messageSubject = PassthroughSubject<Message, NetworkError>()
    private var pieSocket: PieSocket?
    private var channels: [String: Channel] = [:] // Store channels by chatId
    private var messageQueue: [Message] = []
    private let queueLock = NSLock()
    
    var connectionStatus: AnyPublisher<Bool, Never> {
        connectionStatusSubject.eraseToAnyPublisher()
    }
    
    private init() {
        setupPieSocket()
    }
    
    private func setupPieSocket() {
        let options = PieSocketOptions()
        options.setClusterId(clusterId: clusterId)
        options.setApiKey(apiKey: apiKey)
        
        // Enable presence if needed (optional)
        // options.setPresence(presence: true)
        
        pieSocket = PieSocket(pieSocketOptions: options)
    }
    
    func connect() {
        guard let pieSocket = pieSocket else {
            connectionStatusSubject.send(false)
            return
        }
        
        // PieSocket SDK handles connection automatically when you join a channel
        // Connection status will be updated via system:connected event
        connectionStatusSubject.send(true)
        
        // Send queued messages if any
        sendQueuedMessages()
    }
    
    func disconnect() {
        // Leave all channels
        for (chatId, _) in channels {
            pieSocket?.leave(roomId: chatId)
        }
        channels.removeAll()
        connectionStatusSubject.send(false)
    }
    
    func sendMessage(_ message: Message) -> AnyPublisher<Message, NetworkError> {
        guard let channel = getOrCreateChannel(for: message.chatId) else {
            // Queue message if channel not available
            queueMessage(message)
            return Fail(error: NetworkError.noInternetConnection)
                .eraseToAnyPublisher()
        }
        
        // Encode message to JSON string with ISO8601 date encoding
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        
        guard let jsonData = try? encoder.encode(message),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            return Fail(error: NetworkError.unknown)
                .eraseToAnyPublisher()
        }
        
        var messageToSend = message
        
        return Future { [weak self] promise in
            guard let self = self else {
                promise(.failure(.unknown))
                return
            }
            
            // Create PieSocket event with JSON string data
            let event = PieSocketEvent(event: "new_message")
            event.setData(data: jsonString)
            
            // Publish the event
            channel.publish(event: event)
            
            // Mark as sent
            messageToSend.status = .sent
            promise(.success(messageToSend))
        }
        .eraseToAnyPublisher()
    }
    
    func observeMessages(for chatId: String) -> AnyPublisher<Message, NetworkError> {
        // Subscribe to the channel if not already subscribed
        _ = getOrCreateChannel(for: chatId)
        
        // Return filtered messages for this chat
        return messageSubject
            .filter { $0.chatId == chatId }
            .eraseToAnyPublisher()
    }
    
    func subscribeToChat(chatId: String) {
        _ = getOrCreateChannel(for: chatId)
    }
    
    // MARK: - Private Methods
    
    private func getOrCreateChannel(for chatId: String) -> Channel? {
        // Return existing channel if available
        if let existingChannel = channels[chatId] {
            return existingChannel
        }
        
        guard let pieSocket = pieSocket else { return nil }
        
        // Join the channel (roomId)
        let channel = pieSocket.join(roomId: chatId)
        channels[chatId] = channel
        
        // Listen to connection status
        channel.listen(eventName: "system:connected") { [weak self] event in
            DispatchQueue.main.async {
                self?.connectionStatusSubject.send(true)
            }
        }
        
        // Listen to disconnection
        channel.listen(eventName: "system:disconnected") { [weak self] event in
            DispatchQueue.main.async {
                self?.connectionStatusSubject.send(false)
            }
        }
        
        // Listen for new messages
        channel.listen(eventName: "new_message") { [weak self] event in
            self?.handleReceivedMessage(event: event, chatId: chatId)
        }
        
        // Listen for error events
        channel.listen(eventName: "system:error") { [weak self] event in
            let errorData = event.getData()
            print("PieSocket error: \(errorData)")
            DispatchQueue.main.async {
                self?.connectionStatusSubject.send(false)
            }
        }
        
        return channel
    }
    
    private func handleReceivedMessage(event: PieSocketEvent, chatId: String) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        // Get event data as String (getData() returns String, not Optional)
        let eventDataString = event.getData()
        
        // Try to decode the JSON string as Message
        guard let jsonData = eventDataString.data(using: .utf8) else { return }
        
        // Try direct Message decode
        if let message = try? decoder.decode(Message.self, from: jsonData) {
            messageSubject.send(message)
            return
        }
        
        // Try nested format (if wrapped in another JSON structure)
        if let jsonObject = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
            // Check if message is nested in "message" key
            if let messageDict = jsonObject["message"] as? [String: Any],
               let nestedData = try? JSONSerialization.data(withJSONObject: messageDict),
               let message = try? decoder.decode(Message.self, from: nestedData) {
                messageSubject.send(message)
                return
            }
            
            // Check if message is in "data" key
            if let messageDict = jsonObject["data"] as? [String: Any],
               let nestedData = try? JSONSerialization.data(withJSONObject: messageDict),
               let message = try? decoder.decode(Message.self, from: nestedData) {
                messageSubject.send(message)
                return
            }
        }
    }
    
    private func queueMessage(_ message: Message) {
        queueLock.lock()
        defer { queueLock.unlock() }
        messageQueue.append(message)
    }
    
    private func sendQueuedMessages() {
        queueLock.lock()
        let queuedMessages = messageQueue
        messageQueue.removeAll()
        queueLock.unlock()
        
        for message in queuedMessages {
            sendMessage(message)
                .sink(
                    receiveCompletion: { completion in
                        if case .failure = completion {
                            SocketService.shared.queueMessage(message)
                        }
                    },
                    receiveValue: { _ in }
                )
                .cancel()
        }
    }
}
