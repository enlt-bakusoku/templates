---
name: open-project
description: >-
  指定されたアプリを Cursor で開く。WSL で Dev Container を指定されたときも使う。
---

# プロジェクトを開く

`projects/<名前>/` の直下のアプリを対象にする。名前が省略され、会話の文脈から一意に特定できない場合は、開くフォルダを確認する。

通常はワークスペースのルートで、対象のフォルダを新しい Cursor ウィンドウに開く。

```bash
cursor -n "projects/<名前>"
```

Dev Container で開く依頼では、WSL 上で対象アプリに Dev Container の設定があることを確認し、Bakusoku CLI 2.1.2 のコマンドを使う。

```bash
bakusoku open "projects/<名前>"
```

開いたフォルダを伝える。失敗した場合は、コマンドが示した原因を伝える。
