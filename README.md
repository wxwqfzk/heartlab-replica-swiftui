# HeartLab 复刻版 v2（原生 SwiftUI · 无 AI 问询）

按官方 App Store 截图逐页还原的原生 SwiftUI 版本。原应用的 AI 问询 / AI 聊天 / AI 分析入口、页面、付费解锁与 API 调用已全部移除，其余功能本地离线可用。

## 还原页面

- 首页：问候语、心脏评分环（79/100）、心律失常汇总（早搏 274、心率异常 382、QTc 变异 33）、压力仪表、最近心电图
- 心电图详情：红色波形网格 + R/A/V 标注、缩略导航条、详情/HRV/症状分段、PAC/PVC 统计、QTc 弹窗（5 种校正公式）、导出
- 健康：压力水平（51/中等）、HRV 指标、信号质量、改善建议
- 趋势：7/30/90/全部筛选、指标切换（HRV/BPM/QTc/Stress）、折线图、CSV/PDF 按钮
- 心电图列表：记录列表 + 分类筛选
- 分析：心脏评分、关键指标、心律分布

底部 Tab 为 4 个：首页、心电图、健康、趋势（原版 AI Tab 已移除）。

## 技术说明

- 纯原生 SwiftUI，iOS 16+，无 WKWebView、无网络请求
- 数据为结构化样例（对齐官方截图数值），全部在内存/本地
- 页面文字采用原版中文文案

## 构建

GitHub Actions 在 `macos-latest` 上用 XcodeGen 生成工程并编译未签名 IPA。产物：`artifacts/HeartLab-Replica-SwiftUI.ipa`，未签名，需 AltStore / Sideloadly 侧载。
