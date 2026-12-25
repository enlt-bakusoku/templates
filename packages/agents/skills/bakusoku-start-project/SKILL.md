---
name: bakusoku-start-project
description: Bakusoku の SSR・SSG アプリを新規作成する、または企画管理ツールで整理した要求と設計を既存アプリへ引き渡すときに使う。
---

# アプリを作成し、開発を始める

1. 指定された作成先とレンダー方式を確認する。サーバーで描画する場合は SSR、静的サイトは SSG を選ぶ。既存アプリへの引き渡しなら、対象の `package.json` と `firebase.json` を確認し、雛形の展開と Git の初期化を省く。
2. 新規の場合は、作成先に応じて次のどちらかを実行する。以下は SSR の例で、SSG の場合は `--render ssg` を使う。版の指定があれば `-V <タグ>` を付け、なければ対話で選ぶ。

   カレントディレクトリに直接展開する場合は、作成先に `.` を指定する。展開後の `cd` は不要。

   ```bash
   bakusoku project init . --render ssr
   ```

   マージ展開の確認では、同名ファイルが上書きされても問題ないことを確認してから `y` を選ぶ。

   新しいサブディレクトリに展開する場合は、作成先の名前を指定し、展開後に移動する。

   ```bash
   bakusoku project init ./my-app --render ssr
   cd ./my-app
   ```

   作成先に既存の `.git` がある場合は、履歴を保つため Git 初期化の確認で `n` を選ぶ。展開に失敗したら原因を伝え、続きの作業を保留する。
3. 新規アプリは Cursor 向けに設定済み。Codex は `bakusoku agents use codex`、Claude Code は `bakusoku agents use claude` をアプリ直下で実行する。既存アプリの配置先は変更の依頼がある場合だけ切り替える。
4. 要求と設計の引き渡しを依頼された場合は、指定された資料を Markdown で取得し、アプリの `docs/idea/` に `requirements.md` と `design.md` としてコピーする。原本は変更しない。再実行時は不足分だけを追加し、差分があれば上書き前に確認する。
5. 新規アプリでは `pnpm install` の成功後、`pnpm dev:all` で Nuxt とエミュレーターの起動を確認する。作成先と引き渡したファイルを伝える。

課題の登録を依頼された場合は、対象の要求と登録先を確認する。Backlog では `bakusoku-backlog` を使い、登録した課題のリンクを伝える。
