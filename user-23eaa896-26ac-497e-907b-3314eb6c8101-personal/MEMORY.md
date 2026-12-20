# 长期记忆（用户级）

> 蒸馏自 2026-08-24 ~ 2026-11-04 共 12 篇工作日志。只保留跨会话长期有效的结论；过程细节见各工作区 `.workbuddy/memory/` 日志。

## 1. 身份与常驻项目
- 某移动分公司某党支部成员，**党建材料是主线工作**。
- 支委班子 4 人：书记A（书记，主持+小结）、委员B、委员C、委员D（兼记录）；应到/实到均 4 人。
- 另两条线：腾讯「聚智智能体助理级」认证备考；M5Stack Cardputer-Adv 语音助手开发。
- 黄金市场周期分析线（源自《涛动周期论》阅读）：自建 **24 问体检框架**做黄金多因子体检，产 HTML 报告（首份 2026-11-05，评级谨慎中性），习惯多源交叉验证并对矛盾数据标注取中位数。
- 环境：Windows + Git Bash；工作区 `C:\Users\Administrator\WorkBuddy\<时间戳>`；资料常放 `C:\mCloudDownload` 与 `Downloads`。
- 在役手机 **荣耀50**（骁龙778G，出厂安卓11，官方停更于 MagicOS 8.0／安卓14，末版 8.0.0.215，已 EOL），有刷机折腾意愿但接受"不可行"的判断。
- 2026-11-10 新增关注线：**汽车掺甲醇燃料**（两轮纯问答：加甲醇研究总览 + M15 专题）。长期有效口径：现有普通车**不建议也不具备条件**加甲醇（GB 17930 禁人为掺甲醇、M15 无国标且山西地标已废止、河南为 E10 乙醇汽油封闭区、某地市无甲醇加注网络）；国家主线已转 M100/绿醇（GB/T 47585-2026 已实施）；正规路线仅原厂甲醇车（吉利系），网售"甲醇添加剂"直接加油箱有害。

## 2. 输出偏好（硬性）
- 中文、结构化、格式规范；长文档先出 Markdown 梳理稿，需要时导 docx。
- 党建 docx 严格套模板，固定元信息头：会议名称／时间／地点／主持人／记录人／出席人／应到会党员／实到会党员／会议议题／会议内容。**不擅自新增或"统一"格式**，模板小瑕疵也保持原样。
- 发言按角色分配（谁主持、谁领学、谁小结）；书记A小结多为"强调两点/三点"。
- 拆书固定套路：一句话定位 → 逻辑主线 → 逐章拆解（带锚点）→ 核心模型表 → 最深洞见 → 概念速查表 → 跨书呼应。
- 梳理完成后常追加：十句话记忆卡片、2 分钟播客脚本、交互式测验/练习页。
- 抽象论点偏好用**故事／隐喻**重述。
- 技术可行性类咨询（刷机、设备/方案选型）固定口径：**结论先行（可行/不可行）→ 背景事实核查 → 逐路径列阻塞点 → 可执行建议 → 避坑提醒**，并要求"深入分析 + 核实可行后再反馈"，不接受只罗列方案。

## 3. 合规红线（党建）
- 集团警示教育材料严禁经手机、微信、互联网传播；会议记录中案例一律"略"，只记书记提出的要求，不写姓名单位等细节。
- 素材多为扫描 PDF 或 97-2003 PPT（文件头 `d0cf11e0`），标准库难提取，按"略 + 要求"处理。

## 4. 工具链（已验证可复用）
- Python：`.workbuddy\binaries\python\envs\default\Scripts\python.exe`，含 fitz / rapidocr_onnxruntime / PIL / cv2 / numpy / python-docx / edge-tts；基础 runtime 无 OCR 库。
- 扫描 PDF：rapidocr + 断点续跑脚本，输出 TXT 带 `[PAGE NNN]` 锚点，大文件后台跑。
- EPUB：stdlib `zipfile` + `html.parser`；OPF spine 正则常返回 0 → 回退按 `text/part\d+` 文件名排序。
- 无 python-docx／无网络时用纯 OOXML 生成 docx（技能 `local-docx-offline-builder`）；命名空间须用字面量 URL。
- 本地 docx 编辑走 editor_sdk；save 报 10005 锁 → 存新路径再 `cp -f` 覆盖。
- 本地 Excel 跨表取数/填充走 `workbuddy-sheetagent`；取 file_id 用 `open_file open_with_existing=true`（pool 为空时 `get_pool_status` 会报错）。
- `save_file` 报 `[10201] file is occupied` 同 10005：另存新路径再 `cp -f`；若目录里有 `~$xxx.xlsx` 说明 Excel 正打开，`cp` 也会 `Device or resource busy`，只能交付新文件。
- 默认 python env **无 openpyxl**；轻量核对 xlsx 用 stdlib `zipfile` + 正则数 `<row`／`<c r="X\d+"`。
- TTS：edge-tts，`zh-CN-YunxiNeural`。
- Cardputer-Adv：UiFlow2 无线下发大文件必失败 → 拆「4.8KB boot `main.py` + SD 卡 `app.py`」；SD 不能当启动盘；开机瞬间按住键码 `0x60` 强制进菜单。
- Hugging Face 下载：`huggingface.co` 直连常被代理 502 拒绝 → 走 `hf-mirror.com`（`HF_ENDPOINT` 同）；元数据用 `/api/models/<repo>?blobs=true` 取精确 size + LFS SHA-256（`/tree/main` 易被共享限流）；大文件遇「长连接／并发／大分片触发降速」时，用 `curl -C -` 断点续传循环（每轮 60s 新连接 + 定时刷新 CDN 预签名 URL）最稳，固定分片会浪费已传字节；FAT32 U 盘单文件上限 4 GiB，且勿格式化设备用盘。

- 本机 WorkBuddy 双版共存（2026-12-20）：国内版 `Programs\WorkBuddy`（数据 `.workbuddy`）、国际版 `Programs\WorkBuddyAI`（数据 `.workbuddy-ai`），独立卸载项/互斥锁/快捷方式，两版可同时运行；官方国际版直链 `download.codebuddy.ai/workbuddy/saas/win32-x64-user/`，NSIS 装 `/S` 即可，自定义 `/D=` 无效。判渠道看 `product.json` 的 `applicationName`（`workbuddy` / `workbuddy-ai`）。**合规：国际版数据存境外、账号积分与国内版不互通，党建及涉密材料只走国内版。**

## 5. 已完成书目（勿重复 OCR）
控制论与科学方法论／高绩效教练／系统之美／中国古典武学秘籍录·上卷／我们如何思维／中国古代房中养生秘笈／涛动周期论（无原件，据公开版整理）。
前五本均有 `*_文字版.txt` + `*_阅读梳理.md` 于本工作区；引文锚点为 `[PAGE NNN]` 或 `[EPUB NNN]`。待办：拿到《涛动周期论》PDF 后升级为带锚点版。

## 6. 长期母题
诸书互训收口：**让人成为自己思维／系统的负责人，用结构化自反馈代替外部灌输**。势＝结构＝范式＝负反馈环；觉察力 × 责任感；放手得控制。

## 7. 记忆仓库
`~\.workbuddy` 已是 git 仓库（main 分支），`memory-sync.ps1` 提供 push/pull/status，各工作区日志镜像至 `workspaces\`。远端尚未配置。

## 8. 记忆维护约定（用户明确要求）
- **工作区级与用户级 MEMORY.md 都要定期更新**，不能只更新工作区那份。
- 分工：工作区 `MEMORY.md` 记项目内结论与状态；本文件（用户级）只蒸馏**跨项目长期有效**的偏好、习惯、工具链、身份信息，避免写成项目日志。
- 过程细节仍进各工作区 `YYYY-MM-DD.md`（只追加）；有新的长期结论或新偏好时同步刷新本文件，无新增则不必空写。
- 每次更新后若改动了本文件的关键偏好，需在回复中告知用户改了什么。
