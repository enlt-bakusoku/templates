# Firebase の初回設定

以下はアプリのルートで実行する。`PROJECT_ID` は確定済みのプロジェクト ID を使う。途中から再開するときは、既存の Web アプリ、認証設定、DB、バケット、環境ファイルを確認し、不足分だけ進める。

## プロジェクト作成

新規作成が依頼範囲に含まれる場合に実行する。組織の作成先は bksk の保存済み設定 `firebase.folder` を `bksk config get firebase.folder` で確認する。今回だけ指定する場合は数値 ID を `--folder "$FOLDER_ID"` で渡す。既定値の保存は依頼された場合に限り `bksk config set firebase.folder "$FOLDER_ID"` を使う。

```bash
bksk firebase create "$PROJECT_ID"
```

ID が使えない場合は別の ID を勝手に採用しない。既存のエイリアスを保持し、必要なら `.firebaserc` の projects に環境名と ID の対応を追加する。

## Authentication・Web アプリ・Firestore

```bash
pnpm firebase init auth --project "$PROJECT_ID"
bksk firebase init --project "$PROJECT_ID" --email-link
```

1. 標準構成では対話画面でメールとパスワード、Google を選ぶ。既存の `firebase.json` の hosting や functions などが保持されたか差分を確認する。
2. 2つ目のコマンドでメールリンクを含む認証設定を適用し、Web アプリの設定を `.env.<project-id>` に生成する。Web アプリが複数なら対象を特定し `--app-id "$APP_ID"` を付ける。既存ファイルの独自設定を保持し、生成ファイルが Git に含まれないことを確認する。
3. `firebase.json` に firestore がある場合は同時に初期化される。作成前に database と location を確認する。標準構成は `(default)` と `asia-northeast1`。

既存環境でローカルの環境ファイルだけが不足する場合は、Firebase Console の対象 Web アプリの SDK 設定から復元できる。`NUXT_PUBLIC_FIREBASE_` に続くキーは `API_KEY`、`AUTH_DOMAIN`、`PROJECT_ID`、`STORAGE_BUCKET`、`APP_ID`、`MEASUREMENT_ID`。バケットや Analytics の値は利用状況に合わせる。

## Storage

利用する場合は Blaze が有効になってから実行する。

```bash
bksk firebase storage init --project "$PROJECT_ID"
```

デフォルトバケットが作成され、対象の環境ファイルにバケット名が保存されたことを確認する。利用しない場合は公開時の `--only` から `storage` を外す。

## IAM

SSR・Functions を使う場合は、初回公開の前に [IAM と認証の確認](iam.md) の手順で権限を確認する。
