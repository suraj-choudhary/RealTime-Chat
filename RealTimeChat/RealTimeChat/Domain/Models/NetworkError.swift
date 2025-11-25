//
//  NetworkError.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation

enum NetworkError: LocalizedError, Equatable {
    case noInternetConnection
    case connectionTimeout
    case serverError(String)
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .noInternetConnection:
            return "No internet connection. Please check your network settings."
        case .connectionTimeout:
            return "Connection timeout. Please try again."
        case .serverError(let message):
            return "Server error: \(message)"
        case .unknown:
            return "An unknown error occurred. Please try again."
        }
    }
}

