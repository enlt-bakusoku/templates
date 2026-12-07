# タスクとマイグレーション

この雛形は `@enlt-bakusoku/nuxt4` を使うアプリに Firebase Functions を追加するためのもの。タスクとマイグレーションの定義は、Functions のワーカーと Nuxt の管理画面で共有する。

## Nuxt アプリへの追加

Nuxt アプリのルートで `bksk project add functions` を実行する。雛形を `functions/` に展開し、`firebase.json` にコードベースとエミュレーター設定を追加する。

手動でセットアップする場合は、`packages/functions` の中身をアプリの `functions/` にコピーする。既に `functions/` がある場合は、その中身を残す。

アプリの `firebase.json` にある `functions` 配列に、以下のコードベースを追加する。SSR では既存の `nuxt4` を残し、SSG で `functions` がない場合は以下の要素を持つ配列を作る。

```json
{
  "source": "functions/.firebase",
  "codebase": "functions",
  "runtime": "nodejs24",
  "ignore": ["node_modules", ".git", "firebase-debug.log", "firebase-debug.*.log"],
  "predeploy": "pnpm --dir \"$PROJECT_DIR/functions\" build:firebase"
}
```

CLI と手動のどちらの場合も、アプリのルートで依存をインストールし、初回のエミュレーター起動やデプロイの前に `functions/.firebase/` を作る。`@enlt-bakusoku/*` は npmjs の公開パッケージで、インストール時の認証は不要。

```bash
pnpm --dir functions install
pnpm --dir functions build:firebase
```

セットアップ後は、アプリの `dev:all` または `dev:backend` が Functions の監視ビルドも起動する。

## 種類

| 種類 | 起動 | 関数名 |
|------|------|--------|
| タスクワーカー | Cloud Tasks の `onTaskDispatched` | `tasks`。1 本のまま増やす |
| スケジュール実行 | `onSchedule` | `schedule-<周期 id>` |
| マイグレーション | 同じ `tasks` ワーカー。本文の `kind` が `migration` | `tasks` |
| メール | `mails/{mailId}` の作成 | `mails` |

リージョンは `asia-northeast1`、runtime は `nodejs24`。
ワーカーのタイムアウトは 540 秒、メモリは 256MiB。`execute` は `success` で結果を返す。

## 実装するもの

| パス | 中身 |
|------|------|
| `functions/src/v1/task/*.task.ts` | タスクの表示名、入力欄、処理 |
| `functions/src/v1/migrate/*.migrate.ts` | マイグレーションの適用とロールバック |
| `functions/src/v1/schedule/*.schedule.ts` | スケジュールと実行内容 |
| `functions/src/v1/document/` | Firestore トリガー |
| `functions/src/v1/mail/` | メール送信処理 |

タスク、マイグレーション、スケジュールの定義は default export します。1 ファイルから定義の配列を export することもできます。ビルド時に生成される `functions/src/v1/catalog.generated.ts` を Functions と Nuxt が共有します。開発中の監視ビルドでは、定義ファイルを追加・削除するとカタログも更新されます。

定義ファイルを置いたあと、ビルド前にカタログを生成する。

```bash
pnpm exec bakusoku-generate-catalog src/v1
```

生成先は `src/v1/catalog.generated.ts` です。Nuxt はアプリのルートから `functions/src/v1/catalog.generated.ts` を読みます。Nuxt を起動する前に生成します。

開発中も反映するには、Functions の `package.json` に次を置く。`--watch` は定義ファイルの追加と削除を監視し、同じプロジェクトの `typescript` と `tsconfig.json` で監視ビルドも実行する。対象ディレクトリの既定値は `src/v1` である。

```json
{
  "scripts": {
    "build": "bakusoku-generate-catalog && tsc",
    "build:watch": "bakusoku-generate-catalog --watch"
  }
}
```

定義は各ディレクトリの直下からファイル名順に登録される。配列を export したときは、配列の記述順が適用順になる。

適用とロールバックは、計画の受付から完了まで一つずつ進む。キューへの投入に失敗して投入待ちになった実行は、同じ実行 ID で再送するか、実行履歴から取り消す。

```ts
export const tasks = createTasksFunction(tasksBinding)
export const schedule = createSchedules(schedules, taskCatalog)
```

`tasks` の投入先は `locations/asia-northeast1/functions/tasks` です。周期は `schedule` のキーになり、デプロイ名は `schedule-<周期 id>` になります。

## タスク

`functions/src/v1/task/user-notice.task.ts` に、表示と引数、実行処理をまとめて書きます。

```ts
import type { TaskDefinition } from '@enlt-bakusoku/functions'

export default {
  id: 'user-notice',
  name: 'ユーザー通知',
  description: '指定したユーザーへ、指定時刻に通知する',
  fields: [
    { key: 'userId', label: 'ユーザー', type: 'user' },
    {
      key: 'kind',
      label: '種別',
      type: 'select',
      options: [
        { value: 'meal-reminder', label: '食事リマインド' },
        { value: 'digest', label: 'まとめ' },
      ],
    },
  ],
  schema: {
    parse(input: unknown) {
      const data = typeof input === 'object' && input !== null ? input as { userId?: unknown; kind?: unknown } : {}
      if (typeof data.userId !== 'string' || data.userId.trim() === '') {
        throw new Error('ユーザーが必要です。')
      }
      if (data.kind !== 'meal-reminder' && data.kind !== 'digest') {
        throw new Error('種別は候補から選んでください。')
      }
      return { userId: data.userId, kind: data.kind }
    },
  },
  execute: async (context) => {
    const { userId, kind } = context.data
    return { success: true, message: `${userId} の ${kind} を処理した` }
  },
} satisfies TaskDefinition<{ userId: string; kind: string }>
```

`fields` は管理画面の入力である。`text` は自由入力、`select` は `options` から選ぶ、`user` はユーザー一覧から選ぶ。`required` を省くと必須になる。`fields` を省いたタスクは、実行時刻だけ選ぶ。

`id` は英小文字で始め、英小文字、数字、ハイフンだけを使う。ハイフンでは終わらない。

`context.executionId` は台帳と Cloud Tasks の ID である。外部の API へ渡すときは、この値を重複防止キーにする。

## 管理画面

`functions/` があるアプリは、管理者に次の画面を出す。隠すときは `NUXT_PUBLIC_TASKS_ENABLED=false`。

| 画面 | 内容 |
|------|------|
| `/admin/tasks` | タスクの ID、名前、周期、最新の状態。実行と、開始前の停止 |
| `/admin/tasks/<id>` | そのタスクの概要と実行履歴 |
| `/admin/migrations` | 適用状態。到達点を選んで、そこまで実行するか、そこまで戻す |

どちらも `/api/tasks` を呼び、Nitro がログインと管理者を確認する。Firebase Functions の `functions/` とは別の名前である。

タスクの実行では、引数と実行時刻を選ぶ。時刻を空にするとすぐ実行する。時刻は 30 日以内である。停止できるのは、最初の開始が確定する前の実行だけである。

履歴は実行 1 件につき 1 行である。名前、実行 ID、状態、起動元、操作者、予定・開始・終了時刻、試行回数、最後のエラーを出す。タスクの画面はタスクだけ、マイグレーションの画面はマイグレーションだけを出す。

画面の確認は `packages/nuxt4/playground` で行う。

```bash
pnpm --filter @enlt-bakusoku/nuxt4-playground dev:all
```

管理者で `/admin/tasks` と `/admin/migrations` を開く。見本のタスクとマイグレーションは `packages/functions/playground/functions` にあり、Nuxt playground の `functions/` はそこを指す。

## アプリから積む

積む場所は、Firebase Admin を初期化したサーバか Functions である。

```ts
import { buildTaskId, enqueueTask } from '@enlt-bakusoku/functions/enqueue-task'
import { taskCatalog } from '../v1/catalog.generated'

const executionId = buildTaskId(['user-notice', userId, '20261202', '0900'])
await enqueueTask({
  catalog: taskCatalog,
  executionId,
  taskType: 'user-notice',
  data: { userId, kind: 'meal-reminder' },
  scheduleTime: new Date('2026-12-02T09:00:00+09:00'),
  source: 'app',
})
```

`executionId` は、同じ操作の再送では同じ値を使う。別の操作では新しい値にする。同じ ID で同じ要求は、既存の実行を返す。内容が違えば競合になる。`buildTaskId` の各部分は英数字とハイフンだけにし、`_` でつなぐ。

時刻を省くとすぐ実行する。約 1 秒以内と過去の時刻もすぐ実行する。開始前に時刻を変えるときは、その実行を取り消してから、新しい実行 ID で積み直す。開始後は別の実行として積む。

台帳は Firestore の `bksk_task` である。文書 ID は実行 ID。状態は、投入待ち、受付済み、実行中、再試行待ち、完了、失敗、取消、結果不明である。

一時失敗は、同じ実行 ID で初回を含めて 3 回まで試行する。引数が不正なときや、ハンドラが無いときは、その場で失敗にする。試行の上限に達しても結果を確認できないときは、結果不明にする。未登録のタスクと、`success: false` は再試行する。本文が壊れているときは、その実行を終える。同時実行の既定は 80 件である。重い処理は `createTasksFunction` の `rateLimits.maxConcurrentDispatches` で下げる。

処理は再実行されても壊れないように書く。

## 周期

`functions/src/v1/schedule/daily.schedule.ts` に周期を書きます。`tasks` にタスクを登録すると、実行時にキューに積まれます。`InlineScheduleDefinition` の `execute(event)` に処理を書いて直接実行することもできます。

```ts
import type { ScheduleDefinition } from '@enlt-bakusoku/functions'

export default {
  id: 'daily',
  schedule: '0 3 * * *',
  timeZone: 'Asia/Tokyo',
  tasks: [
    {
      id: 'send-digest',
      taskId: 'user-notice',
      data: () => ({ userId: 'example-user', kind: 'digest' }),
    },
  ],
} satisfies ScheduleDefinition
```

この例は「タスク」の `user-notice` を毎日 3 時にキューへ積みます。`example-user` は対象のユーザー ID に置き換えます。

処理をその場で実行する例は `functions/src/v1/schedule/daily-log.schedule.ts` に置きます。

```ts
import type { InlineScheduleDefinition } from '@enlt-bakusoku/functions'
import { logger } from 'firebase-functions/v2'

export default {
  id: 'daily-log',
  schedule: '0 4 * * *',
  timeZone: 'Asia/Tokyo',
  async execute(event) {
    logger.info('Daily schedule started', { scheduleTime: event.scheduleTime })
  },
} satisfies InlineScheduleDefinition
```

`schedule` は Unix crontab か App Engine の記法（例: `every day 03:00`）である。`id` は英小文字で始め、英小文字、数字、ハイフンだけを使う。デプロイ名 `schedule-<id>` が 63 文字を超えない長さにする。登録の `id` と `taskId` は、タスク ID と同じ規則である。`taskId` はカタログにあるタスクを指す。

同じ回の再配信は、周期 ID、予定時刻、登録 ID から同じ実行 ID を作る。起動を逃した回は、管理画面から手動で実行する。

エミュレータの Cloud Tasks は、予定時刻まで待たずに配送する。本番の Cloud Tasks はその時刻まで待つ。エミュレータで cron を自動では撃たない。Emulator UI の Functions から `schedule-<id>` を実行する。

ローカルでは Emulator の Tasks が要る。手動でセットアップしたアプリの `firebase.json` に `emulators.tasks` がなければ、次を足す。ポートは 9499。

```json
"tasks": { "port": 9499, "host": "0.0.0.0" }
```

`bakusoku dev` は `CLOUD_TASKS_EMULATOR_HOST` を Nuxt へ渡す。この変数が無いと、本番の認証情報を要求する。

## マイグレーション

マイグレーションはファイル名順に適用されます。`functions/src/v1/migrate/001-add-status.migrate.ts` のように連番を付けます。ID は英小文字、数字、ハイフンで作り、末尾は英小文字か数字にする。

```ts
import type { MigrationDefinition } from '@enlt-bakusoku/functions'
import { FieldValue } from 'firebase-admin/firestore'

export default {
  id: '001-add-status',
  name: '状態を足す',
  description: '既存の文書に status を書く',
  async execute({ db }) {
    await db.doc('settings/example').set({ status: 'active' }, { merge: true })
    return { success: true, message: 'status を書いた' }
  },
  async rollback({ db }) {
    await db.doc('settings/example').set({ status: FieldValue.delete() }, { merge: true })
    return { success: true, message: 'status を削除した' }
  },
} satisfies MigrationDefinition
```

ロールバックを提供する場合は `rollback` を定義します。

管理画面で到達点を選ぶ。

- ここまで実行は、適用済みの次から、選んだバージョンまでを順に適用する。選んだバージョンも適用する。
- ここまで戻すは、選んだバージョンを残して、それより後を新しい順に戻す。到達点で未適用を選ぶと、適用済みをすべて戻す。戻す版はすべて `reversible` である。

適用済みは、カタログの先頭から連続している必要がある。同じ ID は1件ずつ開始する。成功すると `bksk_migrations` に印が残る。文書 ID はマイグレーション ID。成功済みの適用はスキップする。ロールバックが成功すると印を消す。失敗したロールバックは印を戻し、適用済みのまま再試行できる。範囲の移動は、失敗した版で止まる。前の版が成功してから、次の版を積む。

大量の対象はページ単位で読み、書き込みの結果を確認する。途中から再試行しても、更新済みの対象を安全に処理できるようにする。seed と reset はエミュレータ専用のスクリプトにする。スクリプトは `FIRESTORE_EMULATOR_HOST` があるときだけ動くようにする。

監視ビルドを使わない場合は、定義ファイルを追加したあとに `functions` で `pnpm build` を実行します。

## マイグレーションの復旧

`createMigrationRecoverySchedule()` をエントリーポイントから export してデプロイすると、Cloud Tasks の再配信が終わったあとも停止した計画を検出できる。

```ts
import { createMigrationRecoverySchedule } from '@enlt-bakusoku/functions'

export const migrationsRecovery = createMigrationRecoverySchedule()
```

5 分ごとに進行中の計画を確認し、台帳の最終更新と、リースがある場合はその期限の両方から 1 時間以上経過した計画を復旧待ちにする。マイグレーションを実行できるのは、管理者が復旧を完了してからである。

Nuxt のマイグレーション管理で「復旧する」を開く。結果が不明な場合は対象バージョンの実データを確認し、部分的に変更されていれば整合した状態に直してから「適用済み」か「未適用」を確定する。操作は適用台帳を更新して計画を終了する。途中のバージョンから進める場合は、一覧の現在位置を確認して新しい計画を作成する。Nuxt を使わない場合は、管理者用のサーバーコードから `@enlt-bakusoku/functions/enqueue-task` の `getMigrationPlanStatus()` と `resolveStalledMigrationPlan({ executionId, applied, actorUid })` を使う。結果が分かっている計画では `applied` を省略できる。

## Firestore トリガー

`functions/src/v1/document/user-created.ts` に、ユーザー文書が作られたときの処理を書きます。

```ts
import { logger } from 'firebase-functions/v2'
import { onDocumentCreated } from 'firebase-functions/v2/firestore'

export const userCreated = onDocumentCreated('users/{userId}', (event) => {
  logger.info('User document created', { userId: event.params.userId })
})
```

`functions/src/index.ts` から公開します。

```ts
export { userCreated } from './v1/document/user-created'
```

## メール

Firestore の `mails` に文書を書くと、`mails` 関数が `delivery` を進める。宛先、件名、本文、実際の送信はアプリが持つ。

文書は次の形にする。`text` と `html` は、どちらか一方があればよい。宛先が複数のときは、宛先ごとに文書を分ける。

```ts
await db.collection('mails').doc(mailId).create({
  to: 'user@example.com',
  from: 'アプリ <no-reply@example.com>',
  message: {
    subject: '件名',
    text: '本文',
    html: '<p>本文</p>',
  },
})
```

メール送信を使う場合は、次の例を `functions/src/v1/mail/mails.ts` に置く。監視パスは `mails/{mailId}`。タイムアウトは 60 秒、メモリは 256MiB、リージョンは `asia-northeast1`。関数の再実行は有効で、再実行に乗せる失敗は `RetryableMailDeliveryError` だけである。

この例では SES を使う。プロバイダが未受理と返した失敗だけ `RetryableMailDeliveryError` を投げる。応答が届かなかった再送は二重配信になる。

```ts
import { SendEmailCommand, SESv2Client } from '@aws-sdk/client-sesv2'
import { defineJsonSecret } from 'firebase-functions/params'
import {
  createMailDeliveryFunction,
  createMailDeliveryRecoverySchedule,
  RetryableMailDeliveryError,
  type QueuedMail,
} from '@enlt-bakusoku/functions'

const sesCredentials = defineJsonSecret<{ accessKeyId: string; secretAccessKey: string }>('SES_CREDENTIALS')

async function sendMail(mail: QueuedMail) {
  const client = new SESv2Client({
    region: 'ap-northeast-1',
    credentials: sesCredentials.value(),
    maxAttempts: 1,
  })
  try {
    const result = await client.send(new SendEmailCommand({
      FromEmailAddress: mail.from,
      Destination: { ToAddresses: [mail.to] },
      Content: {
        Simple: {
          Subject: { Data: mail.subject, Charset: 'UTF-8' },
          Body: {
            Text: mail.text === undefined ? undefined : { Data: mail.text, Charset: 'UTF-8' },
            Html: mail.html === undefined ? undefined : { Data: mail.html, Charset: 'UTF-8' },
          },
        },
      },
    }), { abortSignal: AbortSignal.timeout(20_000) })
    return { messageId: result.MessageId ?? null }
  } catch (error) {
    if (error instanceof Error && error.name === 'TooManyRequestsException') {
      throw new RetryableMailDeliveryError('SES throttled', { cause: error })
    }
    throw error
  } finally {
    client.destroy()
  }
}

export const mails = createMailDeliveryFunction(sendMail, { secrets: [sesCredentials] })
export const mailsRecovery = createMailDeliveryRecoverySchedule()
```

`functions/src/index.ts` から公開する。

```ts
export { mails, mailsRecovery } from './v1/mail/mails'
```

`delivery.state` は次のとおり。

| state | 意味 |
|-------|------|
| `STUB` | 送っていない。既定のモード |
| `PROCESSING` | 送信中。処理期限は `delivery.expiresAt` に入る |
| `SUCCESS` | 送信関数が受理した。`messageId` が入る |
| `ERROR` | 送れなかった。`error` はエラー名 |
| `UNKNOWN` | 処理期限を過ぎて送信結果を確認できない。送信サービスの記録を確認する |

送信は文書を作成したときだけ行う。送り直すときは新しい文書を作る。

既定の stub モードでは、通常のメールは `sendMail` を呼ばずに `STUB` を書く。本番で送るときは `functions/.env.<project-id>` に `MAIL_DELIVERY_MODE=live` を書く。`createMailDeliveryFunction(sendMail, { mode: 'live' })` でも同じになる。

受付確認は、stub のまま文書に `connectivityCheck: true` を付ける。送信関数が呼ばれる。`STUB` の文書へこのフィールドを後から足したときも呼ばれる。

`MAIL_DELIVERY_MODE` が未設定のときは、エミュレーターだけ stub になる。それ以外は送信せず、`delivery.state` を `ERROR` にし、`MailDeliveryModeMissing` を書く。

送信関数が `RetryableMailDeliveryError` を投げたときだけ、`delivery` を戻して関数を失敗させ、Cloud Functions の再実行に乗せる。送信サービスが未受理と返した失敗だけ、`rejected: true` を付けて再送する。応答が失われた失敗は `UNKNOWN` にして再送しない。それ以外の失敗は `ERROR` を書いて、関数は成功で終わる。`sendMail` に渡る `attemptId` を、送信側の重複防止キーに使う。

`mailsRecovery` は既定で 5 分ごとに期限切れの `PROCESSING` を `UNKNOWN` に変更します。期限は配信関数のタイムアウトに 60 秒の猶予を加えた時刻です。旧版で期限が記録されなかった文書は、開始時刻と復旧側に指定した `timeoutSeconds` で判定します。送信サービスで受理を確認できた場合は `SUCCESS` と受理 ID を記録し、未受理を確認できた場合だけ新しいメール文書を作成します。

`UNKNOWN` または `ERROR` の文書は、メール ID とログを手がかりに送信サービス側の受付を確認します。受理済みならサーバー側から `delivery.state` を `SUCCESS` に変え、`delivery.messageId` と終了時刻を記録します。未受理を確認できた場合だけ、元の `delivery` を含めずに新しいメール文書を作ります。結果を確認できない間は `UNKNOWN` のまま保ちます。

コレクションやデータベースを変える場合は、配信関数と復旧スケジュールに同じ設定を渡します。配信関数の `timeoutSeconds` を変更した場合は、旧版の文書を判定するために復旧スケジュールにも同じ値を渡します。

ローカルでは Emulator の Firestore に `mails` の文書を作る。Functions のログと、その文書の `delivery.state` を見る。playground の `sendMail` は、`messageId` に `playground-<mailId>` を書く。

## 確認

1. アプリのルートで `pnpm dev:all` を実行して、Nuxt とエミュレーターを起動する
2. 管理者で `/admin/tasks` または `/admin/migrations` を開く
3. [Emulator UI](http://localhost:4000) の Firestore で `bksk_task` と `bksk_migrations` を見る
4. Functions のログは Emulator UI の Functions タブ、または起動中のターミナルで見る

本番では Firebase Console の Functions ログ、または Cloud Logging で見る。実行の要約は `bksk_task` にも残る。

## デプロイ

初回は [Nuxt アプリへの追加](#nuxt-アプリへの追加) の手順で `functions/.firebase/` を作ってから、アプリのルートで実行する。

```bash
pnpm firebase deploy --only functions:functions
```

`predeploy` の `build:firebase` は、コンパイル済みコード、実行用の `package.json`、ロックファイル、npmjs を指定した `.npmrc` を `functions/.firebase/` に用意する。Firebase が環境変数を読み込めるよう、`functions/.env` と `functions/.env.*`（`.example` で終わるファイルを除く）もコピーする。Cloud Build は公開済みの依存パッケージを npmjs から取得する。

周期を足したあとにデプロイする。Firebase が `schedule-<周期 id>` と、それに紐づく Cloud Scheduler を作る。初回は Cloud Scheduler API の有効化を求められることがある。

ファイル置き場は [storage.md](storage.md)。公開手順は [deploy.md](deploy.md)。
