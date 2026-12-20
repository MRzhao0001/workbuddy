"""把本机完整记忆仓库同步为「脱敏副本」并推送到 GitHub。

用法：
    python github-sync.py          # 同步 + 提交（有 remote 则推送）
    python github-sync.py --no-push  # 只同步 + 提交，不推送

流程：源仓库本地提交 -> 复制白名单文件 -> 全量脱敏 -> 提交 -> 推送。
完整未脱敏版本始终留在本机 ~/.workbuddy，不推送。
"""
import argparse
import shutil
import subprocess
import sys
from datetime import datetime
from pathlib import Path

HOME = Path.home()
SRC = HOME / ".workbuddy"
DST = HOME / "WorkBuddy" / "memory-repo-github"
REPL = HOME / "WorkBuddy" / "memory-repo-github.replacements.txt"

# 副本专属文件，不从源覆盖
KEEP_LOCAL = {"README-memory.md", ".gitignore", "github-sync.py"}


def run(cmd, cwd=None, check=True):
    return subprocess.run(cmd, cwd=cwd, check=check, capture_output=True,
                          text=True, encoding="utf-8", errors="replace")


def git(args, cwd):
    return run(["git", "-C", str(cwd), *args], cwd=cwd).stdout


def load_rules():
    rules = []
    for line in REPL.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "==>" not in line:
            continue
        old, new = line.split("==>", 1)
        rules.append((old, new))
    return rules


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--no-push", action="store_true")
    args = ap.parse_args()

    for p in (SRC, DST, REPL):
        if not p.exists():
            sys.exit(f"[error] 缺少路径: {p}")

    print("==> 源仓库本地提交（收集工作区日志）")
    run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass",
         "-File", str(SRC / "memory-sync.ps1"), "push"])

    rules = load_rules()
    src_files = [f for f in git(["ls-files"], SRC).splitlines()
                 if f and not f.startswith("memory/") and f not in KEEP_LOCAL]

    print(f"==> 同步 {len(src_files)} 个文件到脱敏副本")
    for rel in src_files:
        s, d = SRC / rel, DST / rel
        if not s.is_file():
            continue
        d.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(s, d)

    print("==> 清理副本中源已不存在的文件")
    for rel in git(["ls-files"], DST).splitlines():
        if rel in KEEP_LOCAL or rel == "github-sync.py":
            continue
        if not (SRC / rel).is_file() or rel.startswith("memory/"):
            d = DST / rel
            if d.is_file():
                d.unlink()

    print(f"==> 应用 {len(rules)} 条脱敏规则")
    for d in DST.rglob("*"):
        if not d.is_file() or ".git" in d.parts:
            continue
        if d.suffix.lower() not in {".md", ".txt", ".json", ".py", ".ps1", ".svg", ".yaml", ".yml"}:
            continue
        try:
            text = d.read_text(encoding="utf-8-sig")
        except (UnicodeDecodeError, OSError):
            continue
        new = text
        for old, rep in rules:
            new = new.replace(old, rep)
        if new != text:
            with open(d, "w", encoding="utf-8", newline="\n") as f:
                f.write(new)

    print("==> 提交脱敏副本")
    git(["add", "-A"], DST)
    if git(["status", "--porcelain"], DST).strip():
        msg = "memory: sync " + datetime.now().strftime("%Y-%m-%d %H:%M")
        git(["commit", "-q", "-m", msg], DST)
        print("    已提交: " + msg)
    else:
        print("    无变化，跳过提交。")

    remotes = git(["remote"], DST).strip()
    if not args.no_push and remotes:
        print("==> 推送到 GitHub")
        r = run(["git", "-C", str(DST), "push"], check=False)
        if r.returncode != 0:
            sys.exit("[error] push 失败: " + (r.stderr or r.stdout).strip())
        print("    推送完成。")
    elif not args.no_push:
        print("    未配置远端，仅本地提交。")


if __name__ == "__main__":
    main()
