//
//  NetworkReachabilityService.swift
//  RealTimeChat
//
//  Created by suraj_kumar on 26/11/25.
//

import Foundation
import Network
import Combine

protocol NetworkReachabilityServiceProtocol {
    var isConnected: AnyPublisher<Bool, Never> { get }
}

final class NetworkReachabilityService: NetworkReachabilityServiceProtocol {
    static let shared = NetworkReachabilityService()
    
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")
    private let connectionSubject = CurrentValueSubject<Bool, Never>(true)
    
    var isConnected: AnyPublisher<Bool, Never> {
        connectionSubject.eraseToAnyPublisher()
    }
    
    private init() {
        startMonitoring()
    }
    
    private func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            let isConnected = path.status == .satisfied
            DispatchQueue.main.async {
                self?.connectionSubject.send(isConnected)
            }
        }
        monitor.start(queue: queue)
    }
}

