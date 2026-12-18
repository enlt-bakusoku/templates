# デプロイの IAM とログイン確認

## 主体を区別する

権限エラーは、どの主体に何が足りないかを特定してから扱う。Firebase CLI と gcloud のログイン中のアカウントは異なる場合がある。

| 主体 | 役割 |
|---|---|
| デプロイ実行者 | `pnpm firebase deploy` を実行する人。Functions・Hosting・ルールの作成と更新、実行アカウントに対する `iam.serviceAccounts.actAs` が必要 |
| ビルドアカウント | Cloud Build で関数のソースを取得し、イメージを作る。新規プロジェクトでは Compute Engine の既定のサービスアカウント（`<プロジェクト番号>-compute@developer.gserviceaccount.com`） |
| SSR 実行アカウント | Cloud Run 上で Nuxt の SSR を動かす。テンプレートは指定していないので、既定は Compute Engine の既定のサービスアカウント |
| Google 管理のサービスエージェント | Cloud Functions、Cloud Build などが内部で使う。ビルドや実行の主体とは別に、管理者が確認する |

ビルドアカウントと SSR 実行アカウントが同じ場合は、片方の付与がもう片方にも効くことを伝える。

## 初回公開の前に確認する

IAM の確認と付与は `bksk firebase iam` に任せ、`gcloud` で個別に付与しない。アプリのルートで実行する。対象プロジェクトは `.firebaserc` の既定（`firebase use` で設定したもの）を使う。別のプロジェクトは `--project` で指定する。gcloud のアカウントは `gcloud auth list --filter=status:ACTIVE --format='value(account)'` で確認する。

```bash
bksk firebase iam check
bksk firebase iam plan
```

1. `iam check` は読み取り専用。主体ごとに権限の状態が出る。`granted` は付与済み、`missing` は不足、`unknown` は条件付きの付与、プロジェクトに付いた拒否ポリシーの該当、または初回デプロイでプロジェクト全体にしか付与できない権限で判定できない、`blocked` はポリシーを参照できない、既存のカスタムロールの内容が異なる、または推定したアカウントで不足している。
2. 主体の出どころを確認する。未デプロイの SSR 実行アカウントは推定値。CLI は推定値のアカウントに付与しない。アプリが `nitro.firebase.httpsOptions.serviceAccount` などで別のアカウントを指定している場合は `--ssr-account` で渡す。ビルドログなどでビルドアカウントが分かっている場合は `--build-account` で渡す。
3. `iam plan` は `missing` の権限だけをまとめた付与計画と承認値を出す。IAM は変更しない。対象プロジェクト、付与先のアカウント、ロール、付与先のリソースをユーザーに示し、承認を得る。初回デプロイでは Storage と Artifact Registry の付与がプロジェクト全体になり、そのままでは計画に含まれない。含めるには `--allow-project-wide` を付ける。その場合は、プロジェクト全体に効くことをユーザーに明示して承認を得る。
4. 承認されたら、同じオプションで `bksk firebase iam approve <承認値>` を実行する。承認値は計画とアカウントに紐づき、IAM が変わると一致しなくなる。一致しないときは計画を表示し直して、もう一度承認を得る。途中で失敗した場合、CLI は適用済みの操作を取り消さない。適用済みの一覧を確認し、残りを手動で判断する。
5. `unknown` と `blocked` は CLI が付与しない。条件付きの付与、継承、拒否ポリシーの確認や既存ロールの扱いは、プロジェクトや組織の管理者に確認する。IAM の権限がないユーザーには、計画の内容を管理者への依頼として渡す。

初回公開の後は `bksk firebase iam check` を再実行し、実際の関数に設定されたアカウントで照合する。付与直後は反映に数分かかることがある。

## CLI が確認する権限

| 主体 | 用途 | 不足時に付与するロール |
|---|---|---|
| ビルドアカウント | ログの書き込み、ソースの取得、イメージの読み書き | `roles/logging.logWriter`、`roles/storage.objectViewer`、`roles/artifactregistry.writer` |
| SSR 実行アカウント | セッション Cookie の発行（`POST /api/__session`） | カスタムロール `firebaseSessionCreator`（`firebaseauth.users.createSession` のみ） |
| SSR 実行アカウント | 管理 API での失効確認付きのトークン検証 | `roles/firebaseauth.viewer` |
| SSR 実行アカウント | 管理 API とユーザー管理での Firestore の読み書き | `roles/datastore.user` |
| SSR 実行アカウント | VueFire の SSR でのカスタムトークン署名 | 署名先のサービスアカウントに `roles/iam.serviceAccountTokenCreator` |

デプロイ済みの関数がある場合、ビルドアカウントの `roles/storage.objectViewer` と `roles/artifactregistry.writer` は、その関数のソースのバケット（`gcf-v2-sources-<番号>-<リージョン>`）と Artifact Registry のリポジトリ（`gcf-artifacts`）に限定して付与する。初回デプロイではこれらがまだないため、プロジェクト全体への付与になり、`--allow-project-wide` を付けたときだけ計画に含まれる。

`roles/datastore.user` はプロジェクトのすべての DB を読み書きできる。プロジェクト全体の付与なので、`--allow-project-wide` を付けたときだけ計画に含まれる。読み取りだけで足りるアプリや、DB を限定したい場合は、承認の前にユーザーに伝える。アプリが独自に Admin SDK で Auth のユーザー作成・更新・削除を行う場合は、その API の認可を確認してから追加の権限を検討する。

## Cloud Tasks のタスクとマイグレーション

タスク・マイグレーションは `tasks` 関数（Cloud Tasks のワーカー）と、そのキューを使う。`tasks` を deploy した後に、`bksk firebase iam check` と `plan` が次の権限を確認する。キューと Cloud Run サービスは deploy で作られるため、deploy 前は確認できず `blocked` になる。

| 主体 | 操作 | 付与するロール | 付与先 |
|---|---|---|---|
| SSR 実行アカウント | タスクの投入、取り消したタスクの削除 | `roles/cloudtasks.enqueuer`、`roles/cloudtasks.taskDeleter` | キュー `tasks` |
| タスクワーカーの実行アカウント | マイグレーションの次の版の投入、取り消し | 同上 | キュー `tasks` |
| SSR 実行アカウントとタスクワーカーの実行アカウント | OIDC を指定したタスクの作成 | `roles/iam.serviceAccountUser` | 配送アカウント |
| 配送アカウント（OIDC） | ワーカーへの認証付き配送 | `roles/run.invoker` | Cloud Run サービス `tasks` |

配送アカウントは `--task-invoker <メール>` で指定する。指定がなければ、ワーカーの実行アカウントと推定する。Firebase が配送に使うアカウントはまだ確認していないため、推定の間は配送アカウントへの付与と、それに依存する `actAs` を計画に含めず `blocked` にする。ワーカーの設定を確認して、配送に使うアカウントを指定する。

付与先はキュー `tasks` と Cloud Run サービス `tasks` に限る。プロジェクト全体の付与にはならないため、`--allow-project-wide` は不要。

```bash
bksk firebase iam check --task-invoker "$INVOKER"
bksk firebase iam plan --task-invoker "$INVOKER"
bksk firebase iam approve <承認値> --task-invoker "$INVOKER"
```

通常は `approve` で付与する。次は、管理者が個別に確認するときの同等のコマンド例。`$CALLER` は投入や取り消しをする実行アカウント、`$INVOKER` は配送アカウント。

```bash
gcloud tasks queues add-iam-policy-binding tasks --location asia-northeast1 --project "$PROJECT_ID" --member="serviceAccount:$CALLER" --role=roles/cloudtasks.enqueuer
gcloud tasks queues add-iam-policy-binding tasks --location asia-northeast1 --project "$PROJECT_ID" --member="serviceAccount:$CALLER" --role=roles/cloudtasks.taskDeleter
gcloud iam service-accounts add-iam-policy-binding "$INVOKER" --project "$PROJECT_ID" --member="serviceAccount:$CALLER" --role=roles/iam.serviceAccountUser
gcloud run services add-iam-policy-binding tasks --region asia-northeast1 --project "$PROJECT_ID" --member="serviceAccount:$INVOKER" --role=roles/run.invoker
```

タスクを使うアプリでは、deploy 後に次を確認する。

- キューへの投入: 管理画面の操作や投入の応答で、実行 ID と状態が `受付済み` になる。
- 配送の HTTP 2xx: `tasks` 関数のログで、配送が 2xx で返っている。
- 実行台帳の `succeeded`: `bksk_task` の文書の状態が `完了` になる。
- 取り消し時のキューからの削除: 取り消したタスクがキューから消え、ワーカーの実行が始まらない。

## 症状別の確認

- **Cloud Build がソース取得（`gcs-fetcher`、終了コード 3）で止まり、ビルドログが空**。ビルドアカウントにロールがない典型的な状態。2024年以降の新規プロジェクトでは、Cloud Build はレガシーの Cloud Build サービスアカウントではなく Compute Engine の既定のサービスアカウントで動く。組織ポリシーで Editor の自動付与が止まっていると、ソースの読み取り、イメージの書き込み、ログの書き込みがすべて拒否され、ログ書き込みもできないためビルドログが残らない。`iam check` でビルドアカウントの `missing` を確認し、承認後に `iam approve` で付与して、失敗した対象を再デプロイする。ビルドアカウントは `gcloud builds describe "$BUILD_ID" --project "$PROJECT_ID" --region "$REGION" --format='value(serviceAccount)'` でも確認できる。
- **`missing permission on the build service account`**。上と同じくビルドアカウントを確認する。
- **関数は稼働中で、Invoker の設定だけ失敗（`Failed to set the IAM Policy` で `services/server`）**。Cloud Run と Hosting の公開状態を別々に確認する。デプロイ実行者に Cloud Run の IAM を変更する権限がない場合と、組織の共有制限で `allUsers` が拒否された場合がある。後者は組織の公開方針を確認する。一般公開が組織で許可され、対象サービスの IAM 呼び出しチェックの無効化が明示的に承認された場合に限り、`gcloud run services update "$SERVICE" --project "$PROJECT_ID" --region "$REGION" --no-invoker-iam-check` を検討する。アプリ側で認証と認可を維持する。
- **作成が途中で止まった関数**。原因を直した後、削除の影響をユーザーに確認してから `pnpm firebase functions:delete <関数名> --project "$PROJECT_ID"` で削除し、同じデプロイをやり直す。
- **`auth/login-blocked`、`POST /api/__session` が 401**。ブラウザと Cloud Run の同時刻のログで `POST /api/__session` を確認する。`Error minting the cookie` の権限不足と一致したら、SSR 実行アカウントの `firebaseauth.users.createSession` を `iam check` で確認する。エラーコードだけで IAM を変更しない。再ログインで 201 とログイン後の画面を確認する。
- **`[nuxt-vuefire] Error creating custom token`、`iam.serviceAccounts.signBlob` が拒否される**。Cookie 発行後に VueFire の SSR プラグインが `createCustomToken` を呼ぶ。署名先は通常、SSR 実行アカウント自身。署名できる主体はカスタムトークンを発行できるため、付与は対象のサービスアカウント単位にする。
- **発行成功後に `Missing or insufficient permissions`**。ブラウザの Firestore 操作なら、本人の UID、確認済みメール、初回プロフィールの作成項目、既存の文書と公開中のルールを照合する。Admin SDK の拒否なら SSR 実行アカウントの IAM を確認する。再読み込みで解消した場合も初回作成の原因は未確定と記録し、ルールを緩めない。
- **API が 500**。未認証時の 401 だけでは DB 接続を検証できない。サーバーログの拒否された操作と対象を確認する。トークン、Cookie、ユーザーの個人情報を出力しない。

## フォルダでの付与

フォルダの IAM は配下のプロジェクトに継承されるが、プロジェクトごとに異なるサービスアカウントをフォルダで共通化することはできない。同じ主体が配下すべてで必要な場合に限り、組織の管理者が判断する。`iam check` は Policy Troubleshooter が使える環境では継承による付与も確認し、使えない場合はその旨を注意として表示する。

[Cloud Run functions のビルドアカウント](https://docs.cloud.google.com/functions/docs/building) · [Firebase Auth の IAM 権限](https://docs.cloud.google.com/iam/docs/roles-permissions/firebaseauth) · [セッション Cookie](https://firebase.google.com/docs/auth/admin/manage-cookies) · [カスタムトークンと署名](https://firebase.google.com/docs/auth/admin/create-custom-tokens) · [Policy Troubleshooter](https://docs.cloud.google.com/policy-intelligence/docs/troubleshoot-access)
