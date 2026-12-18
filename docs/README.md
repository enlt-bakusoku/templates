# 爆速開発ドキュメント

[v2.1.2 リリースノート](releases/2.1.2.md)

## ドキュメントの位置づけ

| 資料 | 配置場所 | 説明 |
|------|----------|------|
| ガイド | [guide](guide/getting-started.md) | 開発に関わるガイド資料 |
| 設計 | [design](design/architecture.md) | 爆速開発のプロダクトの構成 |

## 爆速開発プロダクト一覧

| 名前 | 役割 | 触る場所 |
|------|------|----------|
| [爆速開発CLI](design/architecture.md#爆速開発cli) | 認証、雛形の展開、開発中のエミュレータ、設定の取得と上書き | ターミナルの `bakusoku` |
| [爆速開発ワークスペース](design/architecture.md#爆速開発ワークスペース) | 着想を要求と設計まで進め、進めると判断したときだけアプリを置く | Cursor |
| [爆速開発テンプレート](design/architecture.md#爆速開発テンプレート) | アプリ雛形、Functions 雛形、ワークスペース、Cursor と Storage の設定。リポジトリは `enlt-bakusoku/templates` | できたアプリのディレクトリ |
| [爆速開発フレームワーク](design/architecture.md#爆速開発フレームワーク) | npm で配布する Nuxt 4 と Firebase Functions の実体。リポジトリは `enlt-bakusoku/frameworks` | 利用者は触らない |
