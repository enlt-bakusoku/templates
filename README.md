# 爆速開発テンプレート

公開する雛形とドキュメントを置く。パッケージは個別に使う。

## ドキュメント

使い方と構成は [docs](docs/README.md)。

## パッケージ

| パス | 内容 |
|------|------|
| [packages/setup](packages/setup) | WSL・Windows 向けの開発環境セットアップ。[セットアップガイド](docs/guide/setup.md) |
| [packages/ssr](packages/ssr) | SSR を適用済みのアプリ雛形。`bakusoku project init --render ssr` |
| [packages/ssg](packages/ssg) | SSG を適用済みのアプリ雛形。`bakusoku project init --render ssg` |
| [packages/functions](packages/functions) | バッチとマイグレーション用の `functions/` 雛形。[Functions ガイド](docs/guide/functions.md) |
| [packages/workspaces](packages/workspaces) | Cursor で開くワークスペース。`bakusoku workspace init` |
| [packages/cursor](packages/cursor) | Cursor のルールとスキル。`bakusoku project init` が適用する |
| [packages/firebase/storage](packages/firebase/storage) | `storage.rules`。`bakusoku project init` が適用する |

`@enlt-bakusoku/nuxt4` と `@enlt-bakusoku/functions` は npmjs の公開パッケージである。

## ライセンス

テンプレートと設定は [MIT-0](LICENSE)、`docs/` は [MIT](docs/LICENSE) で提供する。
