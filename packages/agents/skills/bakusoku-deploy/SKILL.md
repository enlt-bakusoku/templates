---
name: bakusoku-deploy
description: >-
  爆速開発（bksk / @enlt-bakusoku）の Nuxt アプリで「デプロイしたい」「Firebase の初期設定をしたい」
  「本番に再公開したい」と依頼されたときに使う。Firebase の作成と初期化、SSR・SSG・Functions・ルールの選択、
  デプロイ前の IAM の確認と付与、公開後の確認、権限エラーや auth/login-blocked の調査を扱う。
---

# 爆速開発アプリの Firebase デプロイ

## 公開先と範囲を決める

アプリのルートで作業する。手順の相談や事前確認だけなら、リソースの作成・変更や公開は行わない。実行時は変更前に対象プロジェクト、方式、反映するサービスを短く伝える。

1. `package.json`、`firebase.json`、Nuxt 設定、作業ツリーを確認する。Hosting の rewrite、Functions の codebase、`bakusoku-predeploy ssr` または `ssg` の指定から方式を判断する。Nuxt の ssr フラグだけでは決めない。
2. `pnpm firebase login:list` でアカウントを確認し、必要なら `pnpm firebase login` を使う。ユーザー指定と `.firebaserc` のエイリアスを照合し、以後の `PROJECT_ID` には実際の ID を設定する。ディレクトリ名や開発用の `demo-*` から推測しない。
3. `pnpm firebase projects:list` や `pnpm firebase apps:list WEB --project "$PROJECT_ID"` で確認する。403 や一覧にない場合は未作成と断定しない。既存へのアクセスと新規作成のどちらが必要か不明なら確認する。
4. 新規作成または不足するサービスの初期化には [初回設定](references/firebase-setup.md) を読む。再公開で既に設定済みのサービスは初期化し直さない。初期設定のみの依頼なら設定確認で終了する。

## 公開前の確認

SSR・Functions の初回公開、サービスアカウントの変更、権限エラーやログイン障害の調査では [IAM と認証の確認](references/iam.md) を読む。初回公開の前に `bksk firebase iam check` で不足する権限を確認し、付与はユーザーの承認を得てから行う。

- SSR は `.env.<project-id>` が必須。SSG は同名ファイルがない場合だけ `.env` を使う。実際に使われるファイルの `NUXT_PUBLIC_FIREBASE_PROJECT_ID` が公開先と一致し、Web アプリの設定が揃っていることを確認する。環境ファイルの内容をログに出さない。
- 本番ではアプリの既定値も含めてエミュレーター接続とデバッグ表示を確認する。対応するアプリでは本番用ファイルに `APP_ENV=production` と `NUXT_PUBLIC_ENABLE_DEBUG=false` を設定する。開発用の設定を上書きしない。
- SSR・Functions・Storage は Blaze が必要。SSG の Hosting 単体は Spark で利用できる。課金の有効化が必要なら対象を伝え、無断で課金設定を変更しない。
- deploy の predeploy が対象環境でビルドする。SSR の成果物を事前に検証する場合は、同じフックを次のように実行する。`verify:deploy` は `package.json` に定義されている場合に使う。

```bash
GCLOUD_PROJECT="$PROJECT_ID" pnpm exec bakusoku-predeploy ssr
pnpm verify:deploy .output/server
```

## 必要な対象を公開する

`pnpm firebase deploy --project "$PROJECT_ID" --only hosting,functions:nuxt4` を基本形とし、以下から依頼に合う対象を選ぶ。codebase 名は実際の `firebase.json` に合わせる。

| 対象 | --only の値 |
|---|---|
| SSR アプリ | hosting,functions:nuxt4 |
| SSG アプリ | hosting |
| タスク・マイグレーション用 Functions | functions:functions |
| Storage ルール | storage |
| Firestore ルール・インデックス | firestore:rules,firestore:indexes |

初回は必要なルールとインデックスも確認する。ルール変更や削除の影響を確認し、対象外のサービスを含めない。設定済みの全対象を公開する依頼なら `pnpm firebase deploy --project "$PROJECT_ID"` を使う。`storage` の設定があると一括公開に含まれる。

失敗時は反映済みの対象を確認し、原因を直して必要な範囲だけ再試行する。権限が原因なら [IAM と認証の確認](references/iam.md) の症状別の確認に進む。削除の確認を強制オプションで飛ばさない。

## 公開後の確認

タスク・マイグレーションを使う場合は、`tasks` の deploy 後に `bksk firebase iam plan --task-invoker <配送アカウント>` で Cloud Tasks の権限を確認し、[references/iam.md](references/iam.md) の Cloud Tasks の確認項目を行う。

初回公開の後は `bksk firebase iam check` を再実行し、実際の関数に設定されたビルド・実行アカウントで照合する。Hosting 公開後は CLI が返した URL で画面と、該当する場合は読み取り専用 API の応答を確認する。認証を使う場合はセッション発行とログイン後の画面を分けて確認し、未検証の範囲を明示する。プロジェクト ID、反映対象、付与した権限、URL、検証結果、未完了の作業を報告する。
