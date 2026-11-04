# 长期记忆（用户级）

> 蒸馏自 2026-08-24 ~ 2026-11-04 共 12 篇工作日志。只保留跨会话长期有效的结论；过程细节见各工作区 `.workbuddy/memory/` 日志。

## 1. 身份与常驻项目
- 某移动分公司某党支部成员，**党建材料是主线工作**。
- 支委班子 4 人：书记A（书记，主持+小结）、委员B、委员C、委员D（兼记录）；应到/实到均 4 人。
- 另两条线：腾讯「聚智智能体助理级」认证备考；M5Stack Cardputer-Adv 语音助手开发。
- 环境：Windows + Git Bash；工作区 `C:\Users\Administrator\WorkBuddy\<时间戳>`；资料常放 `C:\mCloudDownload` 与 `Downloads`。

## 2. 输出偏好（硬性）
- 中文、结构化、格式规范；长文档先出 Markdown 梳理稿，需要时导 docx。
- 党建 docx 严格套模板，固定元信息头：会议名称／时间／地点／主持人／记录人／出席人／应到会党员／实到会党员／会议议题／会议内容。**不擅自新增或"统一"格式**，模板小瑕疵也保持原样。
- 发言按角色分配（谁主持、谁领学、谁小结）；书记A小结多为"强调两点/三点"。
- 拆书固定套路：一句话定位 → 逻辑主线 → 逐章拆解（带锚点）→ 核心模型表 → 最深洞见 → 概念速查表 → 跨书呼应。
- 梳理完成后常追加：十句话记忆卡片、2 分钟播客脚本、交互式测验/练习页。
- 抽象论点偏好用**故事／隐喻**重述。

## 3. 合规红线（党建）
- 集团警示教育材料严禁经手机、微信、互联网传播；会议记录中案例一律"略"，只记书记提出的要求，不写姓名单位等细节。
- 素材多为扫描 PDF 或 97-2003 PPT（文件头 `d0cf11e0`），标准库难提取，按"略 + 要求"处理。

## 4. 工具链（已验证可复用）
- Python：`.workbuddy\binaries\python\envs\default\Scripts\python.exe`，含 fitz / rapidocr_onnxruntime / PIL / cv2 / numpy / python-docx / edge-tts；基础 runtime 无 OCR 库。
- 扫描 PDF：rapidocr + 断点续跑脚本，输出 TXT 带 `[PAGE NNN]` 锚点，大文件后台跑。
- EPUB：stdlib `zipfile` + `html.parser`；OPF spine 正则常返回 0 → 回退按 `text/part\d+` 文件名排序。
- 无 python-docx／无网络时用纯 OOXML 生成 docx（技能 `local-docx-offline-builder`）；命名空间须用字面量 URL。
- 本地 docx 编辑走 editor_sdk；save 报 10005 锁 → 存新路径再 `cp -f` 覆盖。
- TTS：edge-tts，`zh-CN-YunxiNeural`。
- Cardputer-Adv：UiFlow2 无线下发大文件必失败 → 拆「4.8KB boot `main.py` + SD 卡 `app.py`」；SD 不能当启动盘；开机瞬间按住键码 `0x60` 强制进菜单。

## 5. 已完成书目（勿重复 OCR）
控制论与科学方法论／高绩效教练／系统之美／中国古典武学秘籍录·上卷／我们如何思维／中国古代房中养生秘笈／涛动周期论（无原件，据公开版整理）。
前五本均有 `*_文字版.txt` + `*_阅读梳理.md` 于本工作区；引文锚点为 `[PAGE NNN]` 或 `[EPUB NNN]`。待办：拿到《涛动周期论》PDF 后升级为带锚点版。

## 6. 长期母题
诸书互训收口：**让人成为自己思维／系统的负责人，用结构化自反馈代替外部灌输**。势＝结构＝范式＝负反馈环；觉察力 × 责任感；放手得控制。

## 7. 记忆仓库
`~\.workbuddy` 已是 git 仓库（main 分支），`memory-sync.ps1` 提供 push/pull/status，各工作区日志镜像至 `workspaces\`。远端尚未配置。
