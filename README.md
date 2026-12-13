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
| [packages/agents](packages/agents) | 開発ルールの `.mdc` 原本とスキル。`bakusoku agents use` が各ツール向けに配置する |
| [packages/firebase/storage](packages/firebase/storage) | `storage.rules`。`bakusoku project init` が適用する |

`@enlt-bakusoku/nuxt4` と `@enlt-bakusoku/functions` は npmjs の公開パッケージである。

## ライセンス

テンプレートと設定は [MIT-0](LICENSE)、`docs/` は [MIT](docs/LICENSE) で提供する。

## 免責事項

本プロジェクトは現状のまま提供し、動作や特定の用途への適合性を保証しません。
AI が生成したコードを含め、利用者は内容を確認し、本番環境での利用可否を
ご自身で判断してください。利用にあたっては、依存ライブラリそれぞれの
ライセンスに従ってください。

## 問い合わせ

不具合の報告や改善提案は、このリポジトリの GitHub Issues にお寄せください。
個別サポートは原則として提供しておらず、返信や対応をお約束するものではありません。
[templates Issues](https://github.com/enlt-bakusoku/templates/issues)
