# Bitget Wallet 模拟器（iPhone 原生 iOS）

原生 SwiftUI 实现的 Bitget Wallet 高保真模拟器，目标机型 **iPhone 13 Pro（390×844pt @3x）/ iOS 27.3**，浅色主题，全部资产以 **USDT** 计价。

## 当前状态

- [x] XcodeGen 工程定义、GitHub Actions 云端构建未签名 IPA 的流水线
- [x] 可编译的 SwiftUI 骨架：底部 Tab、首页（数据驱动）、行情、兑换/发现占位、我的
- [x] 演示数据模型 + 本地持久化 + App 内「演示数据控制台」（全部字段可改、JSON 导入导出、重置、价格波动开关）
- [x] 临时 App 图标（来自 App Store 公开素材）
- [ ] 按参考截图拆解设计 tokens、还原 P0/P1 真实界面
- [ ] 交互流程（Swap / 转账 / 收款 / 交易记录 / 钱包管理 / 设置）
- [ ] 实机截图叠加对比、修正比例

## 构建（云端 macOS，产出未签名 IPA）

仓库推送到 GitHub 后自动运行 `.github/workflows/build-ipa.yml`：

1. 安装 XcodeGen，执行 `xcodegen generate`；
2. `xcodebuild archive`（`CODE_SIGNING_ALLOWED=NO`）编译 Release；
3. 打包 `BitgetWalletSim-unsigned.ipa`，在 Actions 的 Artifacts 里下载。

也可以手动触发：Actions → Build unsigned IPA → Run workflow。

## 安装到手机（Sideloadly）

1. iPhone：设置 → 隐私与安全性 → 开启「开发者模式」；
2. Windows 安装官网版 iTunes + iCloud（不能是 Microsoft Store 版）；
3. 打开 Sideloadly，拖入 `BitgetWalletSim-unsigned.ipa`，输入自己的 Apple ID，USB 连接手机，开始签名安装；
4. 首次安装后：设置 → 通用 → VPN 与设备管理 → 信任证书；
5. 免费 Apple ID 有效期 7 天（可用 Sideloadly 自动续签）；付费开发者账号为 1 年。

Bundle ID：`com.jiia.bitgetwalletsim`（与真 Bitget 不同，可共存）。

## 本地目录约定

- `reference/`：真机参考截图/录屏（不入库）
- `.research/`：App Store 公开素材（不入库）
- `BitgetWalletSim/`：SwiftUI 源码与资源

## 设计还原原则

- 画布基准：iPhone 13 Pro 390×844pt；尺寸全部用 pt 标注，不做整体拉伸；
- 状态栏、Home 指示条、导航手势使用系统原生；
- 颜色、字号、圆角、间距从参考截图量取后统一写入 `DesignSystem/Theme.swift`；
- 仅浅色模式（Info.plist 固定 `UIUserInterfaceStyle = Light`）。
