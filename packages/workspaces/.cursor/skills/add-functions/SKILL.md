---
name: add-functions
description: >-
  既存の Bakusoku Nuxt アプリにバッチ用 Firebase Functions を追加する依頼に使う。
---

# バッチ用 Functions を追加する

1. `projects/<名前>/` から対象アプリを特定する。企画から依頼された場合は、ワークスペースルールに従って引き渡し先を確認する。
2. アプリの `package.json` と `firebase.json` を確認する。既に `functions/` や `functions` コードベースがあれば、既存の構成を確認して使う。
3. 追加が必要な場合は対象アプリのルートで実行する。以下は v2.1.2 のアプリ向け。別の版の指定があれば、アプリとの互換性を確認して `--ref` に指定する。

   ```bash
   bakusoku project add functions --ref v2.1.2
   pnpm --dir functions install
   pnpm --dir functions build:firebase
   ```

   各コマンドが成功してから次に進む。雛形の追加後にインストールやビルドが失敗した場合は、失敗した手順から再開する。
4. `firebase.json` の `functions` コードベースと Tasks エミュレーター設定、`functions/.firebase/` のビルド結果を確認する。
