# デプロイ

## 初回の Firebase の設定

### CLI で作成・初期化する場合

アプリのルートで Firebase プロジェクトを作成します。

```bash
pnpm firebase login
bksk firebase create <project-id>
```

組織内の特定の Google Cloud フォルダに作成する場合は、`--folder <folder-id>` に数値のフォルダ ID を指定します。毎回同じフォルダを使う場合は、`bksk config set firebase.folder <folder-id>` で保存できます。

```bash
pnpm firebase init auth
bksk firebase init --project <project-id> --email-link
```

`firebase init auth` でメールとパスワード、Google を選択します。`bksk firebase init` は認証設定を適用し、Web アプリの設定を `.env.<project-id>` に書き込みます。`firebase.json` に設定がある Firestore も初期化します。複数の Web アプリがある場合は `--app-id` を指定します。

Storage を使う場合は、Blaze を有効にしてからデフォルトバケットを初期化します。SSR や Functions のデプロイにも Blaze が必要です。

```bash
bksk firebase storage init --project <project-id>
```

バケット名は `.env.<project-id>` に保存されます。Storage を使わない場合は、デプロイ時に必要な対象を `--only` で指定してください。`firebase.json` に `storage` があると、一括デプロイの対象にも含まれます。

### 手動で初期化する場合

1. [Firebase Console](https://console.firebase.google.com/) でプロジェクトを作る。
    プロジェクト ID は、このあと `.firebaserc` と `.env.<project-id>` で利用する
2. 料金プランを選ぶ。
    SSRで構成する場合、Functionsを利用する場合、Storageを利用する場合は Blaze。
    SSGで構成する場合は Spark。
3. ウェブアプリを追加する
    表示された設定を `.env.<project-id>` に書く。

```env
NUXT_PUBLIC_FIREBASE_API_KEY=
NUXT_PUBLIC_FIREBASE_AUTH_DOMAIN=
NUXT_PUBLIC_FIREBASE_PROJECT_ID=
NUXT_PUBLIC_FIREBASE_STORAGE_BUCKET=
NUXT_PUBLIC_FIREBASE_APP_ID=
NUXT_PUBLIC_FIREBASE_MEASUREMENT_ID=
```

4. `.firebaserc` の `projects.default`など、`projects.<環境名>` に控えたプロジェクトIDに設定する。
    設定すると `firebase use <環境名>`で環境が切り替えれるので推奨する
5. Authentication を有効にし、アプリが使う方法をオンにする。
    メールとパスワード、Google、メールリンクを有効にする
6. Firestore を作る。
    ロケーションは `asia-northeast1`。`firebase.json` の `firestore.location` と同じにする。
    データベース ID は `(default)`。
7. アプリのディレクトリでログインし、プロジェクトを紐付ける。

```bash
pnpm firebase --version
pnpm firebase login
pnpm firebase use <環境名>
```

`pnpm firebase login` は、デプロイする人の権限で行う。

## IAM の確認

SSR や Functions を初めてデプロイする前に、ビルドと SSR の実行に使うサービスアカウントの権限を確認します。Google Cloud CLI（`gcloud`）でログインしてから、アプリのルートで実行します。

```bash
bksk firebase iam check
bksk firebase iam plan
```

新規プロジェクトの Cloud Build は、Compute Engine の既定のサービスアカウントで動きます。組織ポリシーで Editor の自動付与が止まっていると、このアカウントにはロールがありません。この場合、ビルドはソース取得（`gcs-fetcher`）で失敗し、ビルドログも残りません。

`iam plan` は不足する権限の付与計画と承認値を表示し、IAM は変更しません。内容を確認してから、同じオプションで `bksk firebase iam approve <承認値>` を実行すると付与します。初回デプロイの後に `iam check` をもう一度実行し、実際の関数のアカウントで確認してください。確認する権限は [CLI の README](https://github.com/enlt-bakusoku/cli#デプロイ用-iam-の確認と付与) を参照してください。

タスク・マイグレーションを使う場合は、`tasks` 関数を deploy してから `iam plan` を実行します。キューと配送の権限（投入、取り消し、配送アカウントの `actAs`、`run.invoker`）を確認します。配送に使うアカウントは `--task-invoker` で指定します。確認項目は `bakusoku-deploy` スキルの `references/iam.md` の「Cloud Tasks のタスクとマイグレーション」を参照してください。

AI エージェントでデプロイする場合は、スキル `bakusoku-deploy` がこの手順に沿って進めます。既存のアプリには `bakusoku agents use <エージェント>` で配置できます。

## 環境ファイル

SSR の predeploy は、Firebase CLI が指定したデプロイ先プロジェクトに対応する `.env.<project-id>` を読んでビルドする。
このファイルが無いとデプロイは止まるので、デプロイ前には必ず作成してください。

SSG の predeploy は、同じ名前のファイルが無ければ `.env` を使う。

## 方式ごとのコマンド

プランは Firebase の料金プランである。Storage は Blaze が必要。

| 方式 | コマンド | プラン |
|------|----------|--------|
| SSR | `pnpm firebase deploy --only hosting,functions:nuxt4` | Blaze |
| SSG | `pnpm firebase deploy --only hosting` | Spark |
| タスクとマイグレーション | `pnpm firebase deploy --only functions:functions` | Blaze |
| Storage | `pnpm firebase deploy --only storage` | Blaze |

まとめて出すときは `pnpm firebase deploy`。`firebase.json` に無いモジュールは対象にならない。

デプロイ前に、成果物単体で依存を入れてモジュールを読めるかは `pnpm verify:deploy` で確認できる。
