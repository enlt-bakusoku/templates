# デプロイ

## 初回の Firebase の設定

公開先は [Firebase Console](https://console.firebase.google.com/) で作ってください。
作った Firebase プロジェクトのプロジェクトIDは控えておいてください。

1. プロジェクトを作る。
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
