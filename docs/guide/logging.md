# ロギング

爆速開発におけるアプリケーション全体のログ出力方針と使い方である。

## 方針

フレームワークが提供するロガーを使う。

| 領域 | 使うもの | 開発環境 | 本番環境 |
|------|----------|----------|----------|
| UI / SSR（`app/`、stores、plugins） | `useBakusokuLogger(tag)` | コンソール出力 + デバッグ画面連携 | `warn` / `error` のみ出力 |
| サーバー API（`server/api/`、middleware） | `useBakusokuServerLogger(tag)` | 整形コンソール出力 | Google Cloud Logging 向け構造化 JSON |
| バックグラウンド処理（`functions/`） | `import { logger } from 'firebase-functions/v2'` | コンソール出力 | Google Cloud Logging 向け構造化ログ |

## ログレベル

4段階のログレベルを統一して用いる。

| レベル | 用途 | 本番出力（クライアント） | 本番出力（サーバー） | Cloud Logging Severity |
|--------|------|--------------------------|----------------------|------------------------|
| `debug` | 開発時の詳細な診断情報 | × 抑制 | × 抑制 | `DEBUG` |
| `info` | 通常の業務イベント（ログイン、データ更新完了など） | × 抑制 | ○ 出力 | `INFO` |
| `warn` | 異常や注意を要する状態（任意設定の未指定、再試行など） | ○ 出力 | ○ 出力 | `WARNING` |
| `error` | 処理の失敗（API エラー、DB エラー、例外など） | ○ 出力 | ○ 出力 | `ERROR` |

閾値は環境変数で変更できる。
- クライアント: `NUXT_PUBLIC_LOG_LEVEL`（デフォルト: 開発時は `debug`、本番は `warn`）
- サーバー: `LOG_LEVEL`（デフォルト: 開発時は `debug`、本番は `info`）

## 使い方

### 1. クライアント / SSR（`app/` 配下）

Layer により `useBakusokuLogger` が auto-import される。タグ（機能名や画面名）を渡して呼び出す。

```vue
<script setup lang="ts">
const logger = useBakusokuLogger('auth')

function onSubmit() {
  logger.info('ログイン試行を開始しました', { email: form.email })
  try {
    // 処理
  } catch (err) {
    logger.error('ログインに失敗しました', err, { email: form.email })
  }
}
</script>
```

子ロガーを作るときは `withTag` を使う。

```ts
const baseLogger = useBakusokuLogger('billing')
const invoiceLogger = baseLogger.withTag('billing:invoice')
```

### 2. サーバー API（`server/` 配下）

Nitro の `server/utils` から `useBakusokuServerLogger` が auto-import される。

```ts
export default defineEventHandler(async (event) => {
  const logger = useBakusokuServerLogger('users-api')
  const body = await readBody(event)

  try {
    // 処理
    logger.info('ユーザーを更新しました', { uid: id })
    return { success: true }
  } catch (err) {
    logger.error('ユーザー更新に失敗しました', err, { uid: id })
    throw createError({ statusCode: 400, message: '更新失敗' })
  }
})
```

### 3. Functions（`functions/` 配下）

Firebase Functions 2nd gen の標準 `logger` を使う。

```ts
import { logger } from 'firebase-functions/v2'

logger.info('日次集計を開始します', { date: targetDate })
logger.error('日次集計に失敗しました', error)
```

## 機密情報の自動マスク

`useBakusokuLogger` および `useBakusokuServerLogger` に渡されたデータは、出力前に自動でマスク処理（`maskSecrets`）が適用される。

対象キー（大文字小文字不問）:
- `password`, `passwd`
- `secret`
- `token`
- `authorization`
- `apiKey`, `api_key`
- `credential`
- `privateKey`, `private_key`
- `cookie`, `session`, `refresh`

対象キーの値は自動的に `***` に置換される。

## Google Cloud Logging 連携

本番環境（`NODE_ENV=production`）のサーバー処理では、各ログが 1行の構造化 JSON として標準出力／標準エラー出力へ書き出される。

```json
{
  "severity": "INFO",
  "message": "[users-api] ユーザーを更新しました",
  "timestamp": "2026-11-23T07:00:00.000Z",
  "tag": "users-api",
  "data": { "uid": "user-123" }
}
```

Google Cloud Run、Firebase App Hosting、Cloud Functions は標準出力の JSON を自動解釈し、LogEntry の `severity` や `jsonPayload` として Cloud Logging に記録する。GCP コンソールから severity や tag での検索・アラート設定が可能。

## デバッグ画面との連携

開発環境では、`useBakusokuLogger` による出力が自動でデバッグストア（`useBakusokuDebugStore`）に記録される。

- `/debug` 画面: 「アプリログ」カードで一覧表示。レベル（すべて / debug / info / warn / error）によるフィルタリング、ペイロードの展開、クリアが可能。
- Nuxt DevTools: 「Bakusoku」タブの「ログ」からアプリログを確認できる。
