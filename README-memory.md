# WorkBuddy 记忆仓库

这个仓库只跟踪「属于我这个人」的记忆资产，用 Git 做**版本历史 + 换机迁移 + 多机同步**。

## 一、仓库跟踪什么

| 路径 | 内容 | 来源 |
|---|---|---|
| `user-<id>-personal\MEMORY.md` | **用户级长期记忆（真正被读取的那份）** | 由我维护／蒸馏 |
| `MEMORY.md`（根目录） | 同名副本，若存在则保留 | 可选 |
| `SOUL.md` / `IDENTITY.md` / `USER.md` / `BOOTSTRAP.md` | 人格与身份设定 | WorkBuddy 生成 |
| `skills/` | 已安装的个人技能（体积小） | 我安装的 |
| `workspaces/<工作区名>/` | 各工作区 `.workbuddy/memory/` 的镜像副本 | `memory-sync.ps1` 收集 |

**不跟踪**（`.gitignore` 顶层全忽略 + 白名单）：`workbuddy.db`、`projects/*.jsonl`（会话原文，含隐私且体积大）、`plugins/`、`cache/`、`binaries/`、`device-id` 等。

> 本仓库是面向 GitHub 的**脱敏副本**。为符合「不经互联网传播集团警示教育材料」的合规红线，
> 已用 `git filter-repo` 从全部历史中移除 `memory/` 云端画像缓存，并对单位名称、支部名称、
> 支委姓名、内部文件号与台账名做了泛化替换（`memory-repo-github.replacements.txt` 为词表）。
> 完整未脱敏版本保留在本机 `~\.workbuddy`，不推送。

## 二、日常用法

```powershell
cd $env:USERPROFILE\.workbuddy

.\memory-sync.ps1 status      # 看状态
.\memory-sync.ps1 push        # 收集工作区日志 + 提交（有远端则推送）
.\memory-sync.ps1 pull        # 拉到本机并还原到各工作区
```

建议把 `push` 挂成每日计划任务（见下）。

## 三、换电脑怎么迁

**旧机**：`.\memory-sync.ps1 push` → 确认已推到远端。

**新机**：
1. 安装 WorkBuddy，登录同一账号，打开一次，然后**完全退出**（让目录结构生成）。
2. 把仓库克隆到 `%USERPROFILE%\.workbuddy`：

   ```powershell
   # 目录已存在，用「克隆到临时目录再覆盖」的方式，避免 clone 拒绝非空目录
   git clone <远端地址> "$env:TEMP\wb-memory"
   Copy-Item "$env:TEMP\wb-memory\*" "$env:USERPROFILE\.workbuddy\" -Recurse -Force
   Copy-Item "$env:TEMP\wb-memory\.gitignore","$env:TEMP\wb-memory\.gitattributes" "$env:USERPROFILE\.workbuddy\" -Force
   Copy-Item "$env:TEMP\wb-memory\.git" "$env:USERPROFILE\.workbuddy\.git" -Recurse -Force
   ```

3. 还原各工作区日志：`.\memory-sync.ps1 pull`
   - 若新机的工作区文件夹名不同（名字是**创建时间戳**，不是路径），会提示"本机无此工作区"。此时用 `-Force` 会新建目录，但**不会被 WorkBuddy 识别为工作区**——正确做法是：新建同名文件夹，或把 `workspaces\<旧名>` 手动抄进当前工作区的 `.workbuddy\memory\`。
4. 重启 WorkBuddy。

> `settings.json` / 连接器授权不在本仓库内，换机需重新授权，属正常。

## 四、每日自动提交（可选）

```powershell
schtasks /Create /TN "WorkBuddy-Memory-Sync" /SC DAILY /ST 23:30 /TR "powershell -NoProfile -ExecutionPolicy Bypass -File \"%USERPROFILE%\.workbuddy\memory-sync.ps1\" push"
```

删除：`schtasks /Delete /TN "WorkBuddy-Memory-Sync" /F`

## 五、注意

- **`MEMORY.md` 是"结论"，日志是"流水账"。** 2026-11-04 已把 12 篇日志蒸馏成 `user-<id>-personal\MEMORY.md`（约 1.8K 字）。此后每积累若干篇日志，应回补一次——迁移时这份文件才是真正"必带"的东西，Git 只是兜底。
- `memory\*_memory.md` 是**服务端下发的缓存**，每次同步可能被覆盖。把它当"快照"看，不要在这里手改；真正要手写的长期规则放 `MEMORY.md`。
- 仓库含个人偏好与工作内容，**远端务必用私有仓库**。
- 若某天 git 提示 `.git/index.lock`，说明 WorkBuddy 正在写文件，等几秒重试即可。
