---
name: bakusoku-add-functions
description: >-
  既存の Bakusoku Nuxt アプリにバッチ用 Firebase Functions を追加する依頼に使う。
---

# バッチ用 Functions を追加する

1. ユーザーが指定したアプリのルートに移動する。指定がなければ現在のディレクトリを対象とする。
2. `package.json` と `firebase.json` を確認する。既に `functions/` や `functions` コードベースがあれば再追加せず、設定とビルド状況を確認する。SSR の `nuxt4` コードベースは残す。
3. 追加が必要な場合は対象アプリのルートで実行する。アプリと同じタグが分かる場合は最初のコマンドに `--ref <タグ>` を付ける。

   ```bash
   bakusoku project add functions
   pnpm --dir functions install
   pnpm --dir functions build:firebase
   ```

   各コマンドが成功してから次に進む。雛形の追加後にインストールやビルドが失敗した場合は、失敗した手順から再開する。
4. `firebase.json` の `functions` コードベースと Tasks エミュレーター設定、`functions/.firebase/` のビルド結果を確認する。
