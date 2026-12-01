# StoreKit 退款功能测试 - 快速开始

## 项目概述

这是一个使用 StoreKit 2 实现的 iOS 应用，主要功能包括：
- ✅ 产品展示和购买
- ✅ 交易记录查看
- ✅ 退款状态检查
- ✅ 已购买产品管理

## 项目结构

```
StoreKitRefundDemo/
├── StoreKitRefundDemo/
│   ├── StoreKitRefundDemoApp.swift    # 应用入口
│   ├── ContentView.swift              # 主界面（TabView）
│   ├── PurchaseManager.swift          # StoreKit 购买和退款管理
│   ├── Info.plist                     # 应用配置
│   └── Assets.xcassets/               # 资源文件
├── Products.storekit                  # StoreKit 测试配置文件
└── StoreKitRefundDemo.xcodeproj/      # Xcode 项目文件
```

## 设置步骤

### 1. 打开项目
```bash
cd StoreKitRefundDemo
open StoreKitRefundDemo.xcodeproj
```

### 2. 配置 StoreKit 测试环境

1. 在 Xcode 中选择 Scheme：`StoreKitRefundDemo` > `Edit Scheme...`
2. 选择 `Run` > `Options`
3. 在 `StoreKit Configuration` 中选择 `Products.storekit`

### 3. 运行应用

- 选择模拟器或真机
- 按 `Cmd + R` 运行应用

## 功能说明

### 产品列表
- 显示所有可购买的产品
- 支持购买操作
- 支持恢复购买

### 交易记录
- 显示所有历史交易
- 显示退款状态
- 可以查看详细的退款信息

### 已购买产品
- 显示当前用户已购买的产品
- 自动同步购买状态

## 退款功能说明

### StoreKit 2 退款限制

⚠️ **重要提示**：StoreKit 2 不提供直接的退款 API。退款需要通过以下方式：

1. **用户申请退款**：
   - 设置 > Apple ID > 媒体与购买项目 > 购买记录
   - 找到对应购买项目
   - 点击"报告问题"申请退款

2. **应用检查退款状态**：
   - 应用可以检查 `Transaction.refundRequestStatus`
   - 可以获取退款状态：`.none`, `.eligible`, `.userRequested`, `.revoked`

### 在测试环境中测试退款

1. 运行应用并完成测试购买
2. 在 Xcode 中打开 `Products.storekit` 文件
3. 在交易列表中，可以手动设置退款状态：
   - 右键点击交易 > `Refund Transaction`
   - 或选择交易后，在右侧面板设置退款状态
4. 刷新应用中的交易记录，查看退款状态变化

## 产品配置

当前配置的产品ID：
- `com.demo.premium_monthly` - 月度订阅
- `com.demo.premium_yearly` - 年度订阅
- `com.demo.remove_ads` - 非消耗性产品

可以在 `PurchaseManager.swift` 中修改 `productIDs` 数组来添加更多产品。

## 技术要点

### StoreKit 2 核心功能

1. **产品加载**：`Product.products(for:)`
2. **购买**：`Product.purchase()`
3. **交易验证**：`VerificationResult<T>`
4. **交易查询**：`Transaction.currentEntitlements`, `Transaction.all`
5. **退款状态**：`Transaction.refundRequestStatus`

### 关键代码位置

- **购买管理**：`PurchaseManager.swift`
- **退款状态检查**：`PurchaseManager.refundStatusDescription(for:)`
- **交易记录**：`PurchaseManager.loadTransactionHistory()`

## 注意事项

1. 确保在 Xcode Scheme 中配置了 StoreKit 配置文件
2. 测试环境中的购买不会产生实际费用
3. 退款状态在测试环境中可以手动设置
4. 实际生产环境需要配置 App Store Connect 中的产品

## 系统要求

- iOS 15.0+
- Xcode 14.0+
- Swift 5.7+

