# 爆速開発の構成

公開するリポジトリは次の2つである。

- `enlt-bakusoku/frameworks`
    npm で配る Nuxt 4 と Firebase Functions のパッケージ。
- `enlt-bakusoku/templates`
    ドキュメント、アプリ雛形、Functions 雛形、ワークスペース、Cursor と Storage の設定。

CLI `bakusoku`（短縮は `bksk`）は `enlt-bakusoku/cli` にある。
雛形と設定の取得先は `enlt-bakusoku/templates` である。

## 爆速開発CLI

ワークスペースとプロジェクトを初期化する。

- `project init`
    `packages/ssr` または `packages/ssg` を展開し、`packages/agents` の開発ルール・スキルと `packages/firebase/storage` をプロジェクトに適用する。
- `workspace init`
    `packages/workspaces` を展開する。

## 爆速開発ワークスペース

アイディアの着想、要件定義、設計を行うワークスペース。
実体は `enlt-bakusoku/templates` の `packages/workspaces` である。

| 作業 | ファイル |
|------|----------|
| アイディアを出す | `idea.md` |
| 要件定義 | `requirements.md` |
| 設計 | `design.md` |

詳細は [../guide/workspace.md](../guide/workspace.md)。

## 爆速開発テンプレート

リポジトリは `enlt-bakusoku/templates` である。
Nuxt 4 と Firebase の雛形と、CLI が上書きする設定を置く。

| パス | 内容 |
|------|------|
| `packages/ssr` | SSR（Nuxt SSR + Firebase Functions）を適用済みのアプリ雛形 |
| `packages/ssg` | SSG（静的 Hosting）を適用済みのアプリ雛形 |
| `packages/functions` | バッチとマイグレーション用の `functions/` 雛形 |
| `packages/workspaces` | Cursor で開くワークスペース |
| `packages/agents/rules` | 開発ルールの `.mdc` 原本。CLI が選択したツール向けに配置する |
| `packages/agents/skills` | スキルの原本。CLI が選択したツールのスキルディレクトリへコピーする |
| `packages/firebase/storage` | `storage.rules`。プロジェクトの `storage.rules` へ上書きする |
| `docs/` | このドキュメント |

`packages/ssr` と `packages/ssg` は、レンダー方式の `firebase.json` と `nuxt.config.ts` を直下に置いた状態で配る。
`project init --render` がどちらのパッケージを展開するかを選ぶ。

アプリ雛形の中身は次のとおり。

| パス | 内容 |
|------|------|
| `app/` | 画面。ブラウザで動くクライアントを置く |
| `server/` | サーバー側の処理を置く |
| `server/api/` | 画面から使う API を置く |
| `shared/` | 画面とサーバーの両方で使う実装。例はドメインの型と Zod |
| `scripts/` | デプロイ成果物の準備 |

共通の UI と認証は `@enlt-bakusoku/nuxt4` にある。ジョブやマイグレーションが要るときは `packages/functions` の中身をアプリの `functions/` に置く。

画面とデータの細則は、`packages/agents/rules` から配置したルールが持つ。

### ユーザー管理

画面は `@enlt-bakusoku/nuxt4` の layer が持つ。入れるのは `role === 'admin'` だけである。

| 操作 | 経路 | 持つもの |
|------|------|----------|
| 一覧・検索 | クライアント SDK で `users` を読み、画面で絞り込む | ルールが管理者の一覧読取を許す。検索対象は表示名・メール・ロール・uid |
| 作成 | `POST /api/users` | Auth にユーザーを作り、同じ uid で Firestore にプロフィールを書く |
| 編集 | `PUT /api/users/:id` | 表示名・メールは Auth と Firestore の両方。ロールは Firestore だけ |
| 無効化・再有効化 | 同じ PUT の `disabled` | Auth の `disabled` でログインを止める。Firestore の `disabled` は一覧に残す印。有効な管理者の判定は `disabled` と削除待ちも見る |

公開登録で作成できるロールは `user` のみです。公開登録のアカウントはメール未確認で、確認リンクを開くまでログインできません。未確認のパスワードアカウントは同じメールでの再登録でパスワードを引き取ります。確認済みのアカウントは引き取りません。プロフィールが無い確認済みアカウントは、そのパスワードでログインしたときにプロフィールを作ります。ログイン中の作成、それ以外のロールでの作成、既存ユーザーの更新・削除には Firebase ID トークンが必要です。API はトークンを検証したうえで、Firestore のプロフィールから現在の有効な管理者権限を確認します。最後の有効な管理者は無効化、権限変更、削除ができません。無効な管理者と削除待ちの利用者は、管理画面と Firestore の利用者一覧を使えません。Firestore のルールは、利用側の `firestore.rules` に書きます。

保存に失敗したときの扱いは次のとおりです。

- 登録時にプロフィールを保存できなかった場合は、その登録用に作成した Firebase Auth アカウントを取り消します。取り消しにも失敗して登録を再試行できない場合は、サーバーログの `Failed to create user` に記録された UID を使って Auth と Firestore の両方を照合してください。中断した登録の残存データと確認できれば、管理者セッションで `DELETE /api/users/:id` を実行してから登録をやり直せます。
- 編集の保存に失敗した場合は、同じ編集内容で再試行できます。プロフィールには同期時点の Auth の値を反映します。
- 削除が中断された場合、プロフィールの権限を外して「削除待ち」として一覧に残します。管理者は一覧の「削除を再試行」から続行できます。
- 編集で Auth の更新後にプロフィール保存が失敗した場合は、Auth を更新前のメールアドレス、表示名、無効化状態に戻します。パスワードはプロフィール保存の後に変更します。

### Tasks の管理

`functions/` があるアプリでは、管理者の `/admin/tasks` からタスクを実行し、`/admin/migrations` からマイグレーションを実行する。時刻指定タスクは引数と実行時刻を選んで積める。予定は取り消せる。画面は `@enlt-bakusoku/nuxt4` の layer が持つ。Firebase Functions と区別するため、画面名は Tasks にする。隠すときは `NUXT_PUBLIC_TASKS_ENABLED=false`。

タスク台帳、マイグレーション台帳、メールキューはサーバーの Admin SDK で扱います。クライアントからアクセスするアプリ固有のコレクションは、Firestore Rules に個別のルールを追加してください。

### ロギング

ログ出力は、UI・SSR 側は `useBakusokuLogger`、Nitro サーバー側は `useBakusokuServerLogger`、Functions 側は `firebase-functions/v2` の `logger` を使う。

| 実行環境 | 開発環境 | 本番環境 | 連携先 |
|----------|----------|----------|--------|
| クライアント（ブラウザ） | コンソール出力 + `/debug`・DevTools のストア記録 | `warn` / `error` のみコンソール出力 | デバッグ画面（`/debug`、DevTools Bakusoku タブ） |
| サーバー（SSR / Nitro API） | 整形テキスト出力 | 1行 JSON の構造化ログ（`severity`、`message`、`timestamp`、`tag`、`data`、`error`） | Google Cloud Logging（Cloud Run / App Hosting / Functions） |
| Functions（ジョブ・移行） | コンソール出力 | 構造化ログ | Google Cloud Logging |

- ログレベルは `debug` < `info` < `warn` < `error` の4段階。
- 機密情報（`password`, `token`, `secret`, `apiKey` 等）は `maskSecrets` により自動で `***` にマスクされる。
- 詳細は [../guide/logging.md](../guide/logging.md)。

## 爆速開発フレームワーク

リポジトリは `enlt-bakusoku/frameworks` である。npmjs で配るパッケージを持つ。

| パス | 持つもの |
|------|----------|
| `packages/nuxt4` | `@enlt-bakusoku/nuxt4`。共通の UI と認証 |
| `packages/nuxt4/playground` | 画面と認証の動作確認。`/admin/tasks` は functions playground のサンプルで確認する |
| `packages/functions` | `@enlt-bakusoku/functions` |
| `packages/functions/playground` | ジョブとマイグレーションの動作確認 |

パッケージは npmjs の `@enlt-bakusoku/*` から取る。
