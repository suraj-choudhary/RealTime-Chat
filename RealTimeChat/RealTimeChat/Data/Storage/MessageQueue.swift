//
//  MessageQueue.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation
import Combine

protocol MessageQueueProtocol {
    func enqueue(_ message: Message)
    func dequeueAll() -> [Message]
    func clear()
}

final class MessageQueue: MessageQueueProtocol {
    static let shared = MessageQueue()
    
    private var queue: [Message] = []
    private let queueLock = NSLock()
    
    private init() {}
    
    func enqueue(_ message: Message) {
        queueLock.lock()
        defer { queueLock.unlock() }
        queue.append(message)
    }
    
    func dequeueAll() -> [Message] {
        queueLock.lock()
        defer { queueLock.unlock() }
        let messages = queue
        queue.removeAll()
        return messages
    }
    
    func clear() {
        queueLock.lock()
        defer { queueLock.unlock() }
        queue.removeAll()
    }
}

