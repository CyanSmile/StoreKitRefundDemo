//
//  PurchaseManager.swift
//  StoreKitRefundDemo
//
//  StoreKit 2 购买和退款管理
//

import Foundation
import StoreKit
import Combine

@MainActor
class PurchaseManager: ObservableObject {
    static let shared = PurchaseManager()
    
    @Published var products: [Product] = []
    @Published var purchasedProducts: [Product] = []
    @Published var transactions: [Transaction] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private var updateListenerTask: Task<Void, Error>?
    
    // 产品ID列表 - 需要在App Store Connect中配置
    let productIDs = [
        "com.demo.premium_monthly",
        "com.demo.premium_yearly",
        "com.demo.remove_ads"
    ]
    
    init() {
        // 监听交易更新
        updateListenerTask = listenForTransactions()
        
        Task {
            await loadProducts()
            await updatePurchasedProducts()
        }
    }
    
    deinit {
        updateListenerTask?.cancel()
    }
    
    // 加载产品信息
    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            products = try await Product.products(for: productIDs)
            print("✅ 成功加载 \(products.count) 个产品")
        } catch {
            errorMessage = "加载产品失败: \(error.localizedDescription)"
            print("❌ 加载产品失败: \(error)")
        }
    }
    
    // 购买产品
    func purchase(_ product: Product) async throws -> Transaction? {
        let result = try await product.purchase()
        
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await transaction.finish()
            await updatePurchasedProducts()
            return transaction
        case .userCancelled:
            throw PurchaseError.userCancelled
        case .pending:
            throw PurchaseError.pending
        @unknown default:
            throw PurchaseError.unknown
        }
    }
    
    // 检查交易验证
    func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw PurchaseError.failedVerification
        case .verified(let safe):
            return safe
        }
    }
    
    // 更新已购买产品列表
    func updatePurchasedProducts() async {
        var purchased: [Product] = []
        
        for await result in Transaction.currentEntitlements {
            do {
                let transaction = try checkVerified(result)
                
                // 查找对应的产品
                if let product = products.first(where: { $0.id == transaction.productID }) {
                    purchased.append(product)
                }
                
                // 保存交易记录
                if !transactions.contains(where: { $0.id == transaction.id }) {
                    transactions.append(transaction)
                }
            } catch {
                print("❌ 验证交易失败: \(error)")
            }
        }
        
        purchasedProducts = purchased
    }
    
    // 监听交易更新
    private func listenForTransactions() -> Task<Void, Error> {
        return Task.detached {
            for await result in Transaction.updates {
                do {
                    let transaction = try self.checkVerified(result)
                    await self.updatePurchasedProducts()
                    await transaction.finish()
                } catch {
                    print("❌ 处理交易更新失败: \(error)")
                }
            }
        }
    }
    
    // 获取交易记录
    func loadTransactionHistory() async {
        do {
            var allTransactions: [Transaction] = []
            
            // 获取所有历史交易
            for await result in Transaction.all {
                let transaction = try checkVerified(result)
                allTransactions.append(transaction)
            }
            
            // 按时间倒序排列
            transactions = allTransactions.sorted { $0.purchaseDate > $1.purchaseDate }
            
            print("✅ 加载了 \(transactions.count) 条交易记录")
        } catch {
            errorMessage = "加载交易记录失败: \(error.localizedDescription)"
            print("❌ 加载交易记录失败: \(error)")
        }
    }
    
    // 检查交易是否可以退款
    func canRefund(_ transaction: Transaction) -> Bool {
        // 在StoreKit测试环境中，所有交易都可以申请退款
        // 实际环境中需要检查退款状态
        return transaction.refundRequestStatus == nil || 
               transaction.refundRequestStatus == .none
    }
    
    // 获取退款状态描述
    func refundStatusDescription(for transaction: Transaction) -> String {
        guard let status = transaction.refundRequestStatus else {
            return "未申请退款"
        }
        
        switch status {
        case .none:
            return "未申请退款"
        case .eligible:
            return "可申请退款"
        case .userRequested:
            return "用户已申请退款"
        case .revoked:
            return "退款已撤销"
        @unknown default:
            return "未知状态"
        }
    }
    
    // 申请退款（在StoreKit测试环境中）
    // 注意：实际退款需要通过App Store的退款流程，这里只是展示如何检查退款状态
    func requestRefund(for transaction: Transaction) async throws {
        // StoreKit 2 不直接提供退款API
        // 退款需要通过App Store的退款流程
        // 这里我们只能检查退款状态
        
        // 重新加载交易以获取最新状态
        await loadTransactionHistory()
        
        // 检查退款状态
        if let status = transaction.refundRequestStatus {
            switch status {
            case .userRequested:
                print("✅ 退款申请已提交")
            case .revoked:
                print("ℹ️ 退款已撤销")
            default:
                print("ℹ️ 当前退款状态: \(status)")
            }
        }
        
        // 提示用户如何申请退款
        throw PurchaseError.refundNotAvailableInAPI
    }
    
    // 恢复购买
    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await AppStore.sync()
            await updatePurchasedProducts()
            print("✅ 已恢复购买")
        } catch {
            errorMessage = "恢复购买失败: \(error.localizedDescription)"
            print("❌ 恢复购买失败: \(error)")
        }
    }
}

// 购买错误类型
enum PurchaseError: LocalizedError {
    case userCancelled
    case pending
    case failedVerification
    case unknown
    case refundNotAvailableInAPI
    
    var errorDescription: String? {
        switch self {
        case .userCancelled:
            return "用户取消了购买"
        case .pending:
            return "购买待处理"
        case .failedVerification:
            return "交易验证失败"
        case .unknown:
            return "未知错误"
        case .refundNotAvailableInAPI:
            return "退款需要通过App Store申请，无法通过API直接退款。请在设置 > Apple ID > 媒体与购买项目 > 购买记录中申请退款。"
        }
    }
}

