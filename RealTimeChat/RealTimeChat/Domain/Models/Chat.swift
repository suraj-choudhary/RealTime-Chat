//
//  Chat.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation

struct Chat: Identifiable, Codable, Equatable {
    let id: String
    let botId: String
    var lastMessage: String?
    var lastMessageTimestamp: Date?
    var unreadCount: Int
    var messages: [Message]
    
    init(id: String? = nil, botId: String, lastMessage: String? = nil, lastMessageTimestamp: Date? = nil, unreadCount: Int = 0, messages: [Message] = []) {
        // Use botId as id if not provided
        self.id = id ?? botId
        self.botId = botId
        self.lastMessage = lastMessage
        self.lastMessageTimestamp = lastMessageTimestamp
        self.unreadCount = unreadCount
        self.messages = messages
    }
    
    mutating func addMessage(_ message: Message) {
        messages.append(message)
        lastMessage = message.text
        lastMessageTimestamp = message.timestamp
        if message.senderId != "user" {
            unreadCount += 1
        }
    }
    
    mutating func markAsRead() {
        unreadCount = 0
    }
    
    mutating func updateMessageStatus(_ messageId: String, status: Message.MessageStatus) {
        if let index = messages.firstIndex(where: { $0.id == messageId }) {
            messages[index].status = status
        }
    }
}

