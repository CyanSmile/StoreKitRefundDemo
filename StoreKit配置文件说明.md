# StoreKit 配置文件说明

## 创建 StoreKit 配置文件

要在 Xcode 中测试 StoreKit 功能，需要创建 StoreKit 配置文件：

### 步骤：

1. **在 Xcode 中打开项目**
   - 打开 `StoreKitRefundDemo.xcodeproj`

2. **创建 StoreKit 配置文件**
   - 在 Xcode 菜单栏选择：`File` > `New` > `File...`
   - 选择 `StoreKit Configuration File`
   - 命名为 `Products.storekit`
   - 保存到项目根目录

3. **配置产品**
   在 `Products.storekit` 文件中添加以下产品配置：

```json
{
  "identifier" : "Products",
  "nonRenewingSubscriptions" : [],
  "products" : [
    {
      "displayPrice" : "¥12.00",
      "familyShareable" : false,
      "identifier" : "com.demo.premium_monthly",
      "localizations" : [
        {
          "description" : "月度高级会员订阅",
          "displayName" : "高级会员（月度）",
          "locale" : "zh_CN"
        }
      ],
      "productID" : "com.demo.premium_monthly",
      "referenceName" : "Premium Monthly",
      "type" : "SUBSCRIPTION"
    },
    {
      "displayPrice" : "¥108.00",
      "familyShareable" : false,
      "identifier" : "com.demo.premium_yearly",
      "localizations" : [
        {
          "description" : "年度高级会员订阅",
          "displayName" : "高级会员（年度）",
          "locale" : "zh_CN"
        }
      ],
      "productID" : "com.demo.premium_yearly",
      "referenceName" : "Premium Yearly",
      "type" : "SUBSCRIPTION"
    },
    {
      "displayPrice" : "¥6.00",
      "familyShareable" : false,
      "identifier" : "com.demo.remove_ads",
      "localizations" : [
        {
          "description" : "移除所有广告",
          "displayName" : "移除广告",
          "locale" : "zh_CN"
        }
      ],
      "productID" : "com.demo.remove_ads",
      "referenceName" : "Remove Ads",
      "type" : "NON_CONSUMABLE"
    }
  ],
  "settings" : {
    "_failTransactionsEnabled" : false,
    "_storeKitErrors" : []
  },
  "subscriptionGroups" : [
    {
      "id" : "21482007",
      "localizations" : [],
      "name" : "Premium",
      "subscriptions" : [
        "com.demo.premium_monthly",
        "com.demo.premium_yearly"
      ]
    }
  ],
  "version" : {
    "major" : 3,
    "minor" : 0
  }
}
```

4. **在 Scheme 中启用 StoreKit 测试**
   - 选择 Scheme：`StoreKitRefundDemo` > `Edit Scheme...`
   - 选择 `Run` > `Options`
   - 在 `StoreKit Configuration` 中选择 `Products.storekit`

## 测试退款功能

### 在 StoreKit 测试环境中测试退款：

1. **运行应用并完成购买**
   - 在模拟器或真机上运行应用
   - 点击购买按钮完成测试购买

2. **查看交易记录**
   - 切换到"交易记录"标签页
   - 查看已完成的交易

3. **测试退款状态**
   - 在 Xcode 中，打开 `Products.storekit` 文件
   - 在交易列表中，可以手动设置退款状态：
     - 右键点击交易 > `Refund Transaction`
     - 或选择交易后，在右侧面板设置退款状态

4. **查看退款状态变化**
   - 刷新交易记录
   - 查看退款状态的变化

## 注意事项

- StoreKit 2 不提供直接的退款 API
- 实际退款需要通过 App Store 的退款流程
- 在测试环境中，可以通过 StoreKit 配置文件模拟退款状态
- 应用可以检查 `Transaction.refundRequestStatus` 来了解退款状态

