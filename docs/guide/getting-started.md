# はじめ方

新規アプリを手元で動かすまでの手順である。着想から設計に入るときは [workspace.md](workspace.md)。

## 前提

Node.js 24、pnpm 10、git。pnpm は `corepack enable pnpm` で入れると、アプリの `packageManager` の版が使われる。デプロイに使う Firebase CLI は、展開したアプリに入っている `firebase-tools@15.37.0` である。コマンドは `pnpm firebase`。

WSL または Windows に Node.js、Java、pnpm をまとめて用意する手順は [開発ツールのセットアップ](setup.md) を参照する。

## インストール

```bash
curl -fsSL https://alpha-portal-d12c3.web.app/install-bakusoku.sh | BAKUSOKU_VERSION=v2.1.0 bash
bakusoku version
```

`bksk` は `bakusoku` への短縮である。

## 認証

雛形は `enlt-bakusoku/templates`、パッケージは npmjs の `@enlt-bakusoku/*` から取る。どちらも認証は不要である。

## ワークスペースを用意する

着想から始めるときは、ワークスペースを展開して Cursor でそのディレクトリを開く。

```bash
bakusoku workspace init ./workspace
```

中身は `enlt-bakusoku/templates` の `packages/workspaces` である。ブランチまたはタグは `--ref` で指定する。頼み方は [workspace.md](workspace.md)。

## アプリを作る

```bash
bakusoku project init ./my-app
```

版とレンダー方式は対話で選ぶ。決めているときは次のとおり。

```bash
bakusoku project init ./my-app -V v2.1.0 --render ssr
bakusoku project init ./my-app --render ssg
```

| 方式 | 中身 | Firebase のプラン |
|------|------|-------------------|
| `ssr` | Nuxt を Firebase Functions に載せ、Hosting から渡す | Blaze |
| `ssg` | 静的な Hosting のみ | Spark |

コマンドは、選んだ方式の `packages/ssr` または `packages/ssg` を展開する。`firebase.json` と `nuxt.config.ts` は適用済みである。`.npmrc` と `.env` を見本からコピーし、同じタグの Cursor ルールと `storage.rules` を上書きする。最後に Git の初期化を聞く。

## 起動

`.env` の Firebase 設定と、`.firebaserc` のプロジェクト ID を、使う Firebase プロジェクトに合わせる。ローカルだけなら、見本の `demo-no-project` のままでエミュレータは動く。

```bash
cd ./my-app
pnpm install
pnpm dev:all
```

| コマンド | 用途 |
|----------|------|
| `pnpm dev` | Nuxt のみ |
| `pnpm dev:all` | エミュレータと Nuxt |
| `pnpm dev:backend` | エミュレータのみ |
| `pnpm update --latest @enlt-bakusoku/nuxt4` | UI と認証の土台を更新する |
| `bksk project add functions` | Firebase Functionsの機能を追加する。[functions.md](functions.md) |

構成は [architecture.md](../design/architecture.md)。公開は [deploy.md](deploy.md)。

v0 と v1 から現行への移行は対面で行う。
