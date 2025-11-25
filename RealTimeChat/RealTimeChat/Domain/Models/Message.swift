//
//  Message.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation

struct Message: Identifiable, Codable, Equatable {
    let id: String
    let chatId: String
    let text: String
    let timestamp: Date
    let senderId: String
    var status: MessageStatus
    
    enum MessageStatus: String, Codable {
        case sending
        case sent
        case failed
        case delivered
    }
}

extension Message {
    init(text: String, chatId: String, senderId: String = "user") {
        self.id = UUID().uuidString
        self.chatId = chatId
        self.text = text
        self.timestamp = Date()
        self.senderId = senderId
        self.status = .sending
    }
}

