# エージェントの設定と企画の引き渡し

## 開発環境を用意する

初めて使うときは[はじめ方](getting-started.md)に沿って CLI をインストールする。新規アプリは作成先の親ディレクトリで次を実行し、テンプレートの版を選ぶ。静的サイトなら `--render ssg` を指定する。既存アプリの場合は初期化を省き、アプリのルートに移動する。

```bash
bakusoku project init ./my-app --render ssr
cd ./my-app
```

使うエージェントに合わせて次のうち1つを実行し、そのエージェントでアプリのルートを開く。

| ツール | コマンド | スキルの配置先 |
| --- | --- | --- |
| Cursor | `bakusoku agents use cursor` | `.cursor/skills/` |
| Codex | `bakusoku agents use codex` | `.agents/skills/` |
| Claude Code | `bakusoku agents use claude` | `.claude/skills/` |

新規アプリには選んだタグの Cursor 設定が入る。必要なスキルがそろっていれば Cursor のコマンドは省略できる。`agents use` は既定ブランチから取得し、前の配置先にある CLI 管理のルールとスキルを移し替える。以前に `--skills` で絞った場合は、残したい名前を含めて再指定する。例えば `--skills backlog,start-project,add-functions` を付ける。

Codex で既存の `AGENTS.md` を使う場合は、作業前に `.agents/skills/bakusoku/SKILL.md` を参照するよう追記する。

アプリのルートで `pnpm install` を実行し、`pnpm dev:all` で Nuxt とエミュレーターを起動する。

## エージェントへの依頼例

| スキル | 依頼例 |
| --- | --- |
| `bakusoku-start-project` | 指定した要求と設計をこのアプリに引き渡して |
| `bakusoku-start-project` | 隣のディレクトリに `../sample` という SSG アプリを作って |
| `bakusoku-add-functions` | このアプリにバッチ用 Functions を追加して初回ビルドまで確認して |

Functions を手動で追加する場合は [Functions ガイド](functions.md)を参照する。通常の Cursor ウィンドウで開くにはアプリのルートで `cursor -n .` を実行する。WSL から Cursor の Dev Container で開くには、設定のあるアプリのルートで `bakusoku open .` を実行する。

## 企画管理ツールからアプリに渡す

1. 企画管理ツールで要求、受け入れ条件、設計、最初に実装する範囲を確認する。
2. 対象の要求と設計を Markdown に書き出す。エージェントに依頼する場合は、読み取れる資料の場所と引き渡し先のアプリを指定する。
3. アプリに `docs/idea/` を作り、要求を `requirements.md`、設計を `design.md` としてコピーする。既存ファイルがあれば差分を確認して必要な変更だけを反映する。原本は企画管理ツールに残す。
4. 2ファイルの内容と対象アプリを確認し、実装する範囲をエージェントに伝える。

## 旧環境の企画を移行する

旧環境を整理する前に `ideas/` をバックアップし、企画ごとに `idea.md`、`requirements.md`、`design.md` と、引き渡し済みのアプリの `docs/idea/` を照合する。未移行の案や決定事項、要求、設計を企画管理ツールに取り込み、元資料と照合する。開発を続ける企画は上記の手順でアプリに渡す。既存アプリはそのまま使える。
