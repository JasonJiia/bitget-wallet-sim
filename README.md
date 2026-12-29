# Bitget 模拟器（iPhone 原生 iOS）

原生 SwiftUI 实现的 Bitget App 高保真模拟器（按用户实机截图还原），目标机型 **iPhone 13 Pro（390×844pt @3x）/ iOS 27.3**，仅浅色主题，全部资产以 **USDT** 计价可自定义。

> 说明：用户截图对应的是 **Bitget 交易所 App**（底部 Tab：首页 / 行情 / 交易 / TradFi / 资产），不是自托管的 Bitget Wallet。本项目按截图还原该 App；桌面显示名 `Bitget`，图标为 Bitget 交易所图标。

## 当前状态

- [x] XcodeGen 工程定义、GitHub Actions（`macos-26`，Xcode 27）云端构建未签名 IPA（排队较慢时可用 workflow_dispatch 重新派发）
- [x] **首页**：搜索/美股/通知、总资产估值、充值活动、快捷入口、四宫格行情卡、Banner、自选（加密货币/股票卡片、加入自选/自主添加）、社区/直播/…/活动频道与活动卡片
- [x] **行情**：发现（市场简报、6 个筛选、加密货币行情与涨跌家数、股票、商品图表切换与相关标的、链上、机器人工具、财经日历）、自选、加密货币、股票、大宗商品、指数、外汇
- [x] **交易（合约）**：顶部频道、公告、BTCUSDT 永续、全仓/杠杆、资金费率、开仓/平仓、限价单、价格步进/BBO、数量、滑块、止盈止损、可用/可开、买入开多/卖出开空、五档盘口与深度、持仓/委托等底部区域
- [x] **资产**：资产估值、充值/提现/划转、交易账户/理财卡片、资产筛选与持仓列表
- [x] **TradFi**：按录屏中"交易美股，首选 Bitget"片段做的初版页面（待参考截图细化）
- [x] P0 五个 Tab（首页 / 行情 / 交易 / 资产 / TradFi）按实机截图还原
- [x] **P1**：交易页的 现货(TRX/USDT)、链上交易(UGR，含首次进入的免责声明与勾选/倒计时)、跟单、交易机器人、闪兑(USDT⇄USDGO 可输入并演示兑换)；行情「链上交易」Hero 页；行情「加密货币」列表(现货/合约/杠杆 + 分类胶囊 + 涨跌色块)；行情「指数/外汇」表格(国旗双图标 + 涨跌色块)；悬浮小助手菜单里的「每日精选」弹层
- [x] **实时行情引擎**（`Services/MarketDataService.swift`）：每 8 秒轮询，无需 API Key
  - 加密货币现货 / USDT 永续：Bitget 公共接口 `api.bitget.com`（`change24h` 为小数比例，×100 归一化为百分比）
  - 美股/ETF、美股指数、恒指、外汇、黄金：新浪财经 `hq.sinajs.cn` 单次批量请求（带 Referer，GB18030 解码）
  - DAX / FTSE / N225：Yahoo Finance chart 接口轮询（query1 → query2 回退）
  - 链上代币 Snape / 2027 / CARDS：DexScreener tokens 接口（按流动性选主池），每 8 秒轮询一个
  - 轮询之间每 1.5 秒围绕最近一次真实价做有界均值回归微波动（幅度由真实 24h 涨跌幅推导），真实数据到达时立即对齐
- [x] **离线兜底**：内置 `Resources/market-snapshot.json`（`tools/make_snapshot.py` 用上述接口抓取的真实快照 + BTCUSDT 120 根 1 分钟收盘序列）+ 本地缓存 `Documents/market-cache.json`；断网时以真实快照价格为锚点维持模拟，不会脱离真实值
- [x] **演示数据控制台**：账户估值、合约参数、现货/链上参数、文案、全部资产（数量/价格/涨跌/自选）、交易记录、JSON 导入导出、重置、价格波动开关、当前行情数据源 / 最近一次联网结果 / 最近联网更新时间、联网与模拟行情自动刷新开关（关闭后可保留手动修改）
- [x] 演示数据控制台入口（模拟器专用）：资产页长按「资产估值」、资产页右上角历史图标、底部悬浮小助手（菜单：演示数据控制台 / 每日精选）
- [x] 首页「加入自选 / 自主添加」打开自选选择弹层（可搜索并勾选币种/股票/指数/外汇）
- [x] 首页 Banner（90pt 高，含小助手角标）、资产账户卡片字号、市场筛选胶囊、订单簿字号、链上免责声明与每日精选排版按评审意见修正
- [ ] TradFi 页仍为初版（无该 Tab 的实机截图，仅有录屏片段）
- [ ] 币种详情/K 线页、更多弹层与动效尚未做；需要更多参考截图
- [ ] 按实机截图叠加对比继续修正间距与字号

## 安装到手机（Sideloadly）

1. iPhone：设置 → 隐私与安全性 → 开启「开发者模式」；
2. Windows 安装官网版 iTunes + iCloud（不能是 Microsoft Store 版）；
3. 下载最新 `BitgetWalletSim-unsigned.ipa`（Actions Artifacts 是 zip，需解压；或用仓库本地 `dist/`）；
4. 打开 Sideloadly，拖入 IPA，输入自己的 Apple ID，USB 连接手机，开始签名安装；
5. 首次安装后：设置 → 通用 → VPN 与设备管理 → 信任证书；
6. 免费 Apple ID 有效期 7 天（Sideloadly 可自动续签）；付费开发者账号为 1 年。

Bundle ID：`com.jiia.bitgetwalletsim`（与真 Bitget 不同，可共存）。

## 构建

推送到 `main` 自动运行 `.github/workflows/build-ipa.yml`：

1. 安装 XcodeGen，执行 `xcodegen generate`；
2. `xcodebuild archive`（`CODE_SIGNING_ALLOWED=NO`）编译 Release；
3. 打包 `BitgetWalletSim-unsigned.ipa`，在 Actions 的 Artifacts 里下载。

## 本地目录约定

- `reference/`：用户真机截图与录屏（不入库）
- `.research/`：App Store 公开素材与抽帧（不入库）
- `dist/`：本地保存的未签名 IPA（不入库）
- `BitgetWalletSim/`：SwiftUI 源码与资源

## 设计还原原则

- 画布基准：iPhone 13 Pro 390×844pt；尺寸按 pt 标注；
- 状态栏、Home 指示条、导航手势使用系统原生；
- 颜色（黑字、灰卡 #F3F4F6、青色 #45E0F5、涨 #4FB3D0、跌 #EB4978）与字号从参考截图量取后统一写入 `DesignSystem/Theme.swift`；
- 仅浅色模式（Info.plist 固定 `UIUserInterfaceStyle = Light`）。
