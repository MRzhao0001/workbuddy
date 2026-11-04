---
name: local-docx-offline-builder
description: 本地 Office(docx) 离线解析与生成。当无 python-docx、无网络、或本地 Office 编辑通道实例无法就绪时，用 Python 标准库(zipfile + XML)读取或构造 docx。适用于会议记录模板套用、文档格式规范化、批量生成规范文档等场景。触发词：生成 docx、套模板、会议记录排版、离线生成 Word、本地写 docx。
display_name: 本地Docx离线生成
display_name_en: Local Docx Offline Builder
description_zh: 在无 python-docx 与无网络的本地环境，用标准库读取或构造 .docx 文档
description_en: Read or generate .docx using stdlib (zipfile+xml) when python-docx/network unavailable
category: document
version: 1.0.0
author: WorkBuddy
agent_created: true
---

# 本地 Docx 离线解析与生成

## 📝 适用场景

- 需要在**无 python-docx、无网络**的本地沙箱里读取或生成 `.docx`。
- 本地 Office 编辑通道（editor_sdk）的流式 `open_file` 实例起不来、`doc_resolve_document_structure` 报「文档未打开」时，作为 fallback。
- 套用既有 docx 模板（如会议记录），按固定格式批量产出规范文档。

## ⚠️ 核心决策规则

**优先专用工具，失败立即 fallback，禁止硬猜。**
1. 先尝试已安装的 Office/LocalOffice 专用编辑通道（如 `tencent-local-office-edit`）。
2. 若其内部实例无法就绪、或 `python-docx` 缺包且无网可装 → 立即切换纯标准库方案。
3. 不要猜测不支持的字段；不要因为"我没有访问"就放弃——先找能力扩展入口。

## ⚙️ 工作流程

### Step 1: 解析已有 docx（读取文本）

docx 本质是 zip 包，`word/document.xml` 存正文，`word/tables` 通过 `w:tbl` 呈现。

```python
import zipfile, re
from xml.etree import ElementTree as ET

NS = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"

def read_docx(path):
    z = zipfile.ZipFile(path)
    xml = z.read("word/document.xml").decode("utf-8")
    root = ET.fromstring(xml)
    out = []
    for p in root.iter(NS + "p"):
        texts = [t.text or "" for t in p.iter(NS + "t")]
        line = "".join(texts)
        if line.strip():
            out.append(line)
    # 表格：遍历 w:tbl，按 w:tr / w:tc 取单元格
    return "\n".join(out)

print(read_docx(r"C:/path/to/file.docx"))
```

### Step 2: 识别"伪 docx"文件

有些 `.pptx/.docx` 实际是旧版 OLE 二进制（文件头 `d0cf11e0`，即 `D0 CF 11 E0`），`zipfile` 会报错。

```python
with open(path, "rb") as f:
    head = f.read(4)
if head[:4] == b"\xd0\xcf\x11\xe0":
    print("OLE/PPT97 二进制格式，zip 解析失败，需用 olefile 或跳过")
```

- PDF 图片型（扫描件）无法直接提取文本，只能用 PDF 解析库或 OCR，标准库无解——明确告知用户。

### Step 3: 生成规范 docx（纯 OOXML 构造，无需 python-docx）

直接用标准库拼装最小可用 OOXML 包，比依赖第三方包更可控：

```python
import zipfile

def para(text, bold=False, size=24):
    rpr = f'<w:rPr><w:b/></w:rPr>' if bold else ''
    return (f'<w:p><w:r>{rpr}<w:t xml:space="preserve">{text}</w:t></w:r></w:p>')

body = "".join([
    para("某党支部2026年第9次支部大会会议记录", bold=True),
    para("会议时间：2026-08-XX"),
    para("主持人：书记A同志（党支部书记）"),
])

document = (
    '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
    f'<w:body>{body}<w:sectPr/></w:body></w:document>'
)

content_types = '<?xml version="1.0"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
content_types += '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
content_types += '<Default Extension="xml" ContentType="application/xml"/>'
content_types += '<Override PartName="/word/document.xml" Content  Type="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
content_types += '</Types>'

rels = '<?xml version="1.0"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
rels += '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
rels += '</Relationships>'

with zipfile.ZipFile(out_path, "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("[Content_Types].xml", content_types)
    z.writestr("_rels/.rels", rels)
    z.writestr("word/document.xml", document)
```

### Step 4: 校验

生成后用同样的 `zipfile` 重新打开，检查关键文本是否落在 `word/document.xml` 中：

```python
z = zipfile.ZipFile(out_path)
t = z.read("word/document.xml").decode("utf-8")
assert "书记A" in t   # 校验人名/关键字段无笔误（勿误加空格）
```

## 🐞 已知坑点

| 坑 | 现象 | 对策 |
|----|------|------|
| python-docx 未装 | `import docx` 报错 | 改用标准库 zipfile+XML |
| 编辑通道实例未就绪 | `doc_resolve` 报「文档未打开」 | 改用本地 fallback 解析 |
| 旧版 PPT 二进制 | zip 报 Bad magic | 跳过或 olefile |
| PDF 扫描件 | 无文本 | 告知用户无法提取 |
| 文件名中文/非 ASCII | shell 编码乱码 | Bash 调用用 ASCII 引号包裹路径 |
| 姓名误加空格 | `任 莉` | 生成后断言校验 |

## 📌 复用要点

- 会议记录模板套用：先解析模板提取「元信息头 + 议题结构 + 发言层级」，再按固定骨架（主持人开场 → 委员B/委员C/委员D发言 → 书记小结 → 议题决议）填充。
- 不含外部脚本、无敏感信息、纯知识型流程——按 P2 安全直接复用即可。
