//
//  ContentView.swift
//  StoreKitRefundDemo
//
//  主界面：展示产品和交易记录
//

import SwiftUI
import StoreKit

struct ContentView: View {
    @EnvironmentObject var purchaseManager: PurchaseManager
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // 产品列表页
            ProductsView()
                .tabItem {
                    Label("产品", systemImage: "cart")
                }
                .tag(0)
            
            // 交易记录页
            TransactionsView()
                .tabItem {
                    Label("交易记录", systemImage: "list.bullet.rectangle")
                }
                .tag(1)
            
            // 已购买产品页
            PurchasedProductsView()
                .tabItem {
                    Label("已购买", systemImage: "checkmark.circle")
                }
                .tag(2)
        }
    }
}

// 产品列表视图
struct ProductsView: View {
    @EnvironmentObject var purchaseManager: PurchaseManager
    @State private var purchasingProductID: String?
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationView {
            List {
                if purchaseManager.isLoading {
                    ProgressView("加载产品中...")
                } else if purchaseManager.products.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "cart.badge.questionmark")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        Text("暂无产品")
                            .font(.headline)
                            .foregroundColor(.gray)
                        Text("请确保已配置StoreKit配置文件")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                } else {
                    ForEach(purchaseManager.products) { product in
                        ProductRow(
                            product: product,
                            isPurchasing: purchasingProductID == product.id,
                            onPurchase: {
                                await purchaseProduct(product)
                            }
                        )
                    }
                }
            }
            .navigationTitle("产品列表")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("恢复购买") {
                        Task {
                            await purchaseManager.restorePurchases()
                        }
                    }
                }
            }
            .refreshable {
                await purchaseManager.loadProducts()
            }
            .alert("提示", isPresented: $showAlert) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    private func purchaseProduct(_ product: Product) async {
        purchasingProductID = product.id
        defer { purchasingProductID = nil }
        
        do {
            let transaction = try await purchaseManager.purchase(product)
            if transaction != nil {
                alertMessage = "购买成功！"
                showAlert = true
            }
        } catch {
            if let purchaseError = error as? PurchaseError {
                alertMessage = purchaseError.localizedDescription
            } else {
                alertMessage = "购买失败: \(error.localizedDescription)"
            }
            showAlert = true
        }
    }
}

// 产品行视图
struct ProductRow: View {
    let product: Product
    let isPurchasing: Bool
    let onPurchase: () async -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(product.displayName)
                        .font(.headline)
                    Text(product.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Text(product.displayPrice)
                    .font(.title3)
                    .fontWeight(.semibold)
            }
            
            Button(action: {
                Task {
                    await onPurchase()
                }
            }) {
                HStack {
                    if isPurchasing {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Text("购买")
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .disabled(isPurchasing)
        }
        .padding(.vertical, 8)
    }
}

// 交易记录视图
struct TransactionsView: View {
    @EnvironmentObject var purchaseManager: PurchaseManager
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            List {
                if isLoading {
                    ProgressView("加载交易记录中...")
                } else if purchaseManager.transactions.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        Text("暂无交易记录")
                            .font(.headline)
                            .foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                } else {
                    ForEach(purchaseManager.transactions, id: \.id) { transaction in
                        TransactionRow(transaction: transaction)
                    }
                }
            }
            .navigationTitle("交易记录")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("刷新") {
                        Task {
                            isLoading = true
                            await purchaseManager.loadTransactionHistory()
                            isLoading = false
                        }
                    }
                }
            }
            .onAppear {
                Task {
                    isLoading = true
                    await purchaseManager.loadTransactionHistory()
                    isLoading = false
                }
            }
        }
    }
}

// 交易行视图
struct TransactionRow: View {
    let transaction: Transaction
    @EnvironmentObject var purchaseManager: PurchaseManager
    @State private var showRefundInfo = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(transaction.productID)
                        .font(.headline)
                    
                    Text("交易ID: \(String(transaction.id))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("购买时间: \(formatDate(transaction.purchaseDate))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            
            // 退款状态
            HStack {
                Label(
                    purchaseManager.refundStatusDescription(for: transaction),
                    systemImage: refundStatusIcon
                )
                .font(.caption)
                .foregroundColor(refundStatusColor)
                
                Spacer()
                
                if purchaseManager.canRefund(transaction) {
                    Button("查看退款信息") {
                        showRefundInfo = true
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding(.vertical, 8)
        .sheet(isPresented: $showRefundInfo) {
            RefundInfoView(transaction: transaction)
        }
    }
    
    private var refundStatusIcon: String {
        guard let status = transaction.refundRequestStatus else {
            return "checkmark.circle"
        }
        
        switch status {
        case .none:
            return "checkmark.circle"
        case .eligible:
            return "exclamationmark.triangle"
        case .userRequested:
            return "arrow.uturn.backward"
        case .revoked:
            return "xmark.circle"
        @unknown default:
            return "questionmark.circle"
        }
    }
    
    private var refundStatusColor: Color {
        guard let status = transaction.refundRequestStatus else {
            return .green
        }
        
        switch status {
        case .none:
            return .green
        case .eligible:
            return .orange
        case .userRequested:
            return .blue
        case .revoked:
            return .red
        @unknown default:
            return .gray
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }
}

// 退款信息视图
struct RefundInfoView: View {
    let transaction: Transaction
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var purchaseManager: PurchaseManager
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // 交易信息
                    SectionView(title: "交易信息") {
                        InfoRow(label: "产品ID", value: transaction.productID)
                        InfoRow(label: "交易ID", value: String(transaction.id))
                        InfoRow(
                            label: "购买时间",
                            value: formatDate(transaction.purchaseDate)
                        )
                        InfoRow(
                            label: "过期时间",
                            value: transaction.expirationDate != nil ?
                                formatDate(transaction.expirationDate!) : "永久"
                        )
                    }
                    
                    // 退款状态
                    SectionView(title: "退款状态") {
                        InfoRow(
                            label: "当前状态",
                            value: purchaseManager.refundStatusDescription(for: transaction)
                        )
                        
                        if let revocationDate = transaction.revocationDate {
                            InfoRow(
                                label: "撤销时间",
                                value: formatDate(revocationDate)
                            )
                        }
                        
                        if let revocationReason = transaction.revocationReason {
                            InfoRow(
                                label: "撤销原因",
                                value: String(describing: revocationReason)
                            )
                        }
                    }
                    
                    // 退款说明
                    SectionView(title: "如何申请退款") {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("StoreKit 2 不提供直接的退款API。要申请退款，请按照以下步骤：")
                                .font(.body)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                StepView(number: 1, text: "打开 iPhone/iPad 设置")
                                StepView(number: 2, text: "点击 Apple ID（你的名字）")
                                StepView(number: 3, text: "选择「媒体与购买项目」")
                                StepView(number: 4, text: "点击「购买记录」")
                                StepView(number: 5, text: "找到对应的购买项目")
                                StepView(number: 6, text: "点击「报告问题」申请退款")
                            }
                            .padding(.top, 8)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)
                    }
                }
                .padding()
            }
            .navigationTitle("退款信息")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }
}

// 信息行视图
struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .padding(.vertical, 4)
    }
}

// 步骤视图
struct StepView: View {
    let number: Int
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number).")
                .fontWeight(.bold)
                .foregroundColor(.blue)
                .frame(width: 24)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// 分段视图
struct SectionView<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .padding(.bottom, 4)
            
            content
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// 已购买产品视图
struct PurchasedProductsView: View {
    @EnvironmentObject var purchaseManager: PurchaseManager
    
    var body: some View {
        NavigationView {
            List {
                if purchaseManager.purchasedProducts.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.badge.questionmark")
                            .font(.system(size: 50))
                            .foregroundColor(.gray)
                        Text("暂无已购买产品")
                            .font(.headline)
                            .foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                } else {
                    ForEach(purchaseManager.purchasedProducts) { product in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(product.displayName)
                                .font(.headline)
                            Text(product.description)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("价格: \(product.displayPrice)")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("已购买产品")
            .refreshable {
                await purchaseManager.updatePurchasedProducts()
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(PurchaseManager.shared)
}

