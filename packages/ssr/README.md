# 爆速開発テンプレート

`@enlt-bakusoku/nuxt4` を使った新規プロジェクトの雛形です。
このファイルは作成するアプリに応じて書き換えてください。

## 前提

- Node.js 24
- pnpm 10.34.9（`corepack enable` で `packageManager` の版が使われる）
- Firebase CLI 15.37.0（Dev Container に同梱。デプロイは `pnpm firebase`）
- `@enlt-bakusoku/*` は npmjs の公開パッケージ（認証不要）
- 新規作成は `bakusoku project init`（[導入ガイド](../../docs/guide/getting-started.md)）

## セットアップ

```bash
cp .npmrc.example .npmrc

cp .env.example .env
# Firebase 設定を更新

pnpm install
```

## ワークツリーのセットアップ

新しいワークツリーのルートで実行します。

```bash
pnpm setup:worktree
```

依存をまだインストールしていないワークツリーでは、`pnpm dlx --package @enlt-bakusoku/nuxt4 bakusoku-setup-worktree` で起動できます。

コピー元は Git の共通ディレクトリから自動検出します。別のワークツリーを
コピー元にする場合や bare リポジトリの場合は、次のように指定してください。

```bash
pnpm setup:worktree /path/to/source
```

- `.env` と `data/` をコピーします。コピー先にあればそのまま保持し、
  コピー先にもコピー元にもなければエラーで終了します。
- `.npmrc` がない場合は、コピー先の `.npmrc.example` から作成します。
- 既存のシンボリックリンクは保持します。
- コピーした `.env` と `.npmrc` の権限を `600` に設定します。
- ルートで `pnpm install` を実行します。`functions/package.json` がある構成では
  `functions/` でも実行します。
- 依存は `pnpm install` で取り直す。認証とネットワーク接続が必要です。

## レンダー方式

このパッケージは SSR（Nuxt SSR + Firebase Functions）を適用済みである。`firebase.json` と `nuxt.config.ts` は直下にある。SSG は `packages/ssg` を使う。`bakusoku project init --render ssr` はこのパッケージを展開する。

## 開発

| コマンド | 用途 |
|---------|------|
| `pnpm dev` | Nuxt のみ |
| `pnpm dev:all` | Emulator と Nuxt を起動する |
| `pnpm dev:backend` | Emulator を起動する |
| `pnpm emulators:start` | Emulator を単独で起動する |
| `pnpm emulators:stop` | このアプリの Emulator を停止してデータを保存する |
| `pnpm functions:shell` | ビルド済みの Functions を対話シェルで開く |

エミュレーターのプロジェクト ID は `.env` の `NUXT_PUBLIC_FIREBASE_PROJECT_ID` を使う。デプロイ先は `pnpm firebase login` と `pnpm firebase use --add` で設定する。

`functions/` を追加した場合、`dev:all` と `dev:backend` は Functions の監視ビルドも起動する。追加手順は [Functions ガイド](../../docs/guide/functions.md) を参照。

サービスアカウント鍵が必要なときは、標準の `GOOGLE_APPLICATION_CREDENTIALS` を設定する。CLI は親プロセスと `.env` の環境変数を引き継ぐ。

`pnpm dev` で Nuxt を単独起動する場合は、`GCLOUD_PROJECT` に `.env` の `NUXT_PUBLIC_FIREBASE_PROJECT_ID` と同じ値を設定する。Admin SDK のプロジェクト ID 解決に使われる。

## このテンプレートの範囲

Nuxt playground と同じログイン、登録、認証済みホーム、パスワード変更、開発用デバッグの画面構成です。ホームとデバッグはレイヤーのダッシュボードレイアウトを使います。

画面は framework の共通コンポーネントをインポートして表示します。ページ側にはルート設定と認証ミドルウェアを置き、画面の実装は framework で管理します。

更新時は `pnpm install`、`pnpm build` を実行し、Firebase を設定した環境でログイン・登録・ログアウトを確認してください。

共通画面の利用には、これらのコンポーネントを含む framework の公開版への依存更新が必要です。

### Firebase 成果物

Firebase 向け Nuxt ビルドでは、フレームワークがデプロイ用のロックファイルと `.npmrc` を用意します。Cloud Build は公開済みの依存パッケージを npmjs から取得します。

別の functions コードベースは functions/.firebase を source に設定する。
`packages/functions` の `build:firebase` がコンパイル済みコード、実行用の `package.json`、専用のロックファイルを生成します。

`pnpm verify:deploy` は、一時環境で成果物のインストールとモジュール読み込みを確認する。
単一コードベースだけを検証する場合は
`pnpm verify:deploy functions/.firebase` を指定できる。
