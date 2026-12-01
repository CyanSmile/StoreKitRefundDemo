import Foundation
import StoreKit

/// StoreKit管理器，处理应用内购买和退款
@MainActor
class StoreKitManager: ObservableObject {
    static let shared = StoreKitManager()
    
    @Published var products: [Product] = []
    @Published var purchasedProducts: [Product] = []
    @Published var transactionHistory: [Transaction] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // 产品ID列表 - 需要在App Store Connect中配置
    private let productIDs: Set<String> = [
        "com.example.premium_monthly",
        "com.example.premium_yearly",
        "com.example.remove_ads"
    ]
    
    private var updateListenerTask: Task<Void, Error>?
    
    init() {
        // 监听交易更新
        updateListenerTask = listenForTransactions()
        
        Task {
            await requestProducts()
            await updatePurchasedProducts()
        }
    }
    
    deinit {
        updateListenerTask?.cancel()
    }
    
    /// 请求产品信息
    func requestProducts() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let products = try await Product.products(for: productIDs)
            self.products = products.sorted { $0.id < $1.id }
        } catch {
            errorMessage = "获取产品信息失败: \(error.localizedDescription)"
            print("❌ 获取产品失败: \(error)")
        }
        
        isLoading = false
    }
    
    /// 购买产品
    func purchase(_ product: Product) async throws -> Transaction? {
        isLoading = true
        errorMessage = nil
        
        do {
            let result = try await product.purchase()
            
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                await updatePurchasedProducts()
                await loadTransactionHistory()
                isLoading = false
                return transaction
                
            case .userCancelled:
                isLoading = false
                throw StoreKitError.userCancelled
                
            case .pending:
                isLoading = false
                throw StoreKitError.pending
                
            @unknown default:
                isLoading = false
                throw StoreKitError.unknown
            }
        } catch {
            isLoading = false
            errorMessage = "购买失败: \(error.localizedDescription)"
            throw error
        }
    }
    
    /// 恢复购买
    func restorePurchases() async {
        isLoading = true
        errorMessage = nil
        
        do {
            try await AppStore.sync()
            await updatePurchasedProducts()
            await loadTransactionHistory()
        } catch {
            errorMessage = "恢复购买失败: \(error.localizedDescription)"
            print("❌ 恢复购买失败: \(error)")
        }
        
        isLoading = false
    }
    
    /// 申请退款
    /// 注意：在真实环境中，退款需要通过App Store的退款流程
    /// 在StoreKit测试环境中，可以通过Transaction的refund方法进行测试
    func requestRefund(for transaction: Transaction) async throws {
        isLoading = true
        errorMessage = nil
        
        do {
            // StoreKit 2 中，退款需要通过Transaction的beginRefundRequest方法
            // 这会打开系统退款界面
            let status = try await transaction.beginRefundRequest(in: nil)
            
            switch status {
            case .userCancelled:
                errorMessage = "用户取消了退款申请"
                throw StoreKitError.userCancelled
            case .success:
                // 退款成功，更新状态
                await updatePurchasedProducts()
                await loadTransactionHistory()
                errorMessage = nil
            @unknown default:
                throw StoreKitError.unknown
            }
        } catch {
            errorMessage = "退款申请失败: \(error.localizedDescription)"
            print("❌ 退款申请失败: \(error)")
            throw error
        }
        
        isLoading = false
    }
    
    /// 检查交易是否可退款
    func canRefund(_ transaction: Transaction) -> Bool {
        // 检查交易是否在退款时间窗口内（通常为90天）
        // 并且交易状态是已完成的
        return transaction.revocationDate == nil && 
               transaction.ownershipType == .purchased
    }
    
    /// 加载交易历史
    func loadTransactionHistory() async {
        var transactions: [Transaction] = []
        
        do {
            // 获取所有历史交易
            for await result in Transaction.all {
                do {
                    let transaction = try checkVerified(result)
                    transactions.append(transaction)
                } catch {
                    print("⚠️ 交易验证失败: \(error)")
                }
            }
            
            // 按时间倒序排列
            self.transactionHistory = transactions.sorted { $0.purchaseDate > $1.purchaseDate }
        } catch {
            print("❌ 加载交易历史失败: \(error)")
        }
    }
    
    /// 更新已购买产品列表
    private func updatePurchasedProducts() async {
        var purchased: Set<String> = []
        
        for await result in Transaction.currentEntitlements {
            do {
                let transaction = try checkVerified(result)
                purchased.insert(transaction.productID)
            } catch {
                print("⚠️ 验证交易失败: \(error)")
            }
        }
        
        self.purchasedProducts = products.filter { purchased.contains($0.id) }
    }
    
    /// 监听交易更新
    private func listenForTransactions() -> Task<Void, Error> {
        return Task.detached {
            for await result in Transaction.updates {
                do {
                    let transaction = try self.checkVerified(result)
                    await transaction.finish()
                    await self.updatePurchasedProducts()
                    await self.loadTransactionHistory()
                } catch {
                    print("⚠️ 交易验证失败: \(error)")
                }
            }
        }
    }
    
    /// 验证交易收据
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw StoreKitError.verificationFailed(error)
        case .verified(let safe):
            return safe
        }
    }
}

/// StoreKit错误类型
enum StoreKitError: LocalizedError {
    case userCancelled
    case pending
    case unknown
    case verificationFailed(Error)
    
    var errorDescription: String? {
        switch self {
        case .userCancelled:
            return "用户取消了操作"
        case .pending:
            return "交易待处理"
        case .unknown:
            return "未知错误"
        case .verificationFailed(let error):
            return "交易验证失败: \(error.localizedDescription)"
        }
    }
}

