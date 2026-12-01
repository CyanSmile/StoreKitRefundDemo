//
//  StoreKitRefundDemoApp.swift
//  StoreKitRefundDemo
//
//  Created on 2024
//

import SwiftUI

@main
struct StoreKitRefundDemoApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(PurchaseManager.shared)
        }
    }
}

