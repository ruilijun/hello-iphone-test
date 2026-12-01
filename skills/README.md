# ios-ipa-via-github-actions

一个 Codex 技能：让 Codex 用 **GitHub Actions** 把 Swift / Python 项目打成**未签名的 .ipa**，供 TrollStore 免签安装。不需要 Mac，不需要 Apple 开发者账号，不需要签名证书。

## 安装（选一种）

### 方式 1：脚本（推荐）

Windows（PowerShell，在本解压目录里）：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

macOS / Linux：

```bash
bash ./install.sh
```

### 方式 2：手动复制

把 `ios-ipa-via-github-actions` 整个文件夹放到：

- Windows：`C:\Users\<你的用户名>\.codex\skills\`
- macOS / Linux：`~/.codex/skills/`

完成后重启 Codex。技能会出现在可用技能列表里（名字：`ios-ipa-via-github-actions`）。

### 方式 3：用 skill-installer 从 GitHub 安装

如果你装了官方的 `skill-installer` 技能，可以让 Codex 执行：

```bash
python scripts/install-skill-from-github.py \
  --repo ruilijun/hello-iphone-test \
  --path skills/ios-ipa-via-github-actions \
  --ref skills
```

## 使用

在 Codex 里直接说，例如：

> 把 `D:\myapp` 这个项目打成 ipa，用 TrollStore 安装

或者显式调用：`$ios-ipa-via-github-actions`

## 它要求你准备什么

- 一个 GitHub 账号和一个仓库（私有公开都行）
- 一个有 `repo` + `workflow` 权限的 token（classic），只在当前会话里交给 Codex，不要写进技能文件
- iOS 工程需要是 Xcode 能直接构建的工程（手写 `project.pbxproj` 也可以）
- GitHub 要能分到 macOS 运行器：`runs-on` 用 `macos-15`；如果任务 1-2 秒被取消或一直排队，是 GitHub 容量问题，不是代码问题

## 目录结构

```text
ios-ipa-via-github-actions/
└── SKILL.md     技能指令（Codex 读取）
```

## 说明

- 技能里没有任何个人信息、token 或本机路径，可以安全分享。
- 技能基于真实踩坑整理：BOM、`-target` 而不是 `-scheme`、pbxproj 三处登记、长字符串导致类型检查超时、macOS 运行器容量、Release 直链交付等。
- 技能只描述流程，所有提交和构建仍然使用接受者自己的 GitHub 账号与 token。
