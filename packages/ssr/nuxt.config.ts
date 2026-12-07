import { resolve } from 'node:path'

export default defineNuxtConfig({
  compatibilityDate: '2025-07-15',
  ssr: true,
  devtools: {
    enabled: true,

    timeline: {
      enabled: true,
    },
  },
  typescript: {
    typeCheck: false,
  },
  // Layer: UI / VueFire / stores / plugins / middleware / server
  // Module: #bakusoku/user-schemas
  extends: ['@enlt-bakusoku/nuxt4/layer'],
  modules: ['@enlt-bakusoku/nuxt4'],
  bakusoku: {
    userSchemas: './shared/schemas/user',
  },
  css: ['~/assets/css/main.css'],
  // Layer の vuefire デフォルトを上書きする場合のみ記載
  // vuefire: { ... },
  nitro: {
    externals: {
      // Firebase CLI resolves the CommonJS entry even when Nitro traces ESM.
      // resolve from cwd so configs/profiles/ssr 経由のコピーでも同じパスになる。
      traceInclude: [
        resolve(process.cwd(), 'node_modules/firebase-functions/lib/v2/index.js'),
      ],
    },
    firebase: {
      gen: 2,
      httpsOptions: {
        region: 'asia-northeast1',
        maxInstances: 3,
      },
    },
  },
  runtimeConfig: {
    public: {
      appEnv: process.env.APP_ENV || 'development',
      enableDebug: process.env.NUXT_PUBLIC_ENABLE_DEBUG !== 'false',
    },
  },
})
