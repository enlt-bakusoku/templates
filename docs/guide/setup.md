# 開発ツールのセットアップ

Dev Containerを使わず、WSLまたはWindowsにmiseと開発ツールを用意する。
インターネット接続が必要。管理者ではなく、開発に使う一般ユーザーで実行する。

両スクリプトはNode.js 24系、Java（Temurin）21系、pnpm 10.34.9を
`mise use --global` でインストール・設定する。NodeとJavaは指定系列の最新を取得する。
既存のmiseは再利用し、この3ツールのユーザー共通のバージョン設定を更新する。
プロジェクトにmise設定がある場合は、そちらが優先される。

## WSL（Bash）

WSL の Bash で実行する。`templates` リポジトリのクローンは不要。
curlがない場合は先に `sudo apt-get update && sudo apt-get install -y curl ca-certificates` を実行する。

```bash
curl -fsSL \
  https://raw.githubusercontent.com/enlt-bakusoku/templates/v2.1.0/packages/setup/install-wsl.sh \
  -o install-wsl.sh &&
bash install-wsl.sh &&
source ~/.bashrc
```

`~/.bashrc` にmiseの有効化を追加する。zshなど他のシェルは別途有効化が必要。

## Windows（PowerShell）

Windows 側の PowerShell で、`templates` リポジトリのルートから実行する。

```powershell
.\packages\setup\install-windows.ps1
```

スクリプトの実行ポリシーで拒否された場合、組織のポリシーで許可されている環境では
`Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` を実行してから再実行する。
ダウンロードしたファイルの場合は内容を確認して `Unblock-File .\packages\setup\install-windows.ps1` を実行する。

実行したPowerShellの `$PROFILE.CurrentUserAllHosts` にmiseの有効化を追加する。
Windows PowerShell 5.1とPowerShell 7はプロファイルが別なので、普段使う方で実行する。
完了後はPowerShellを開き直し、エディタも再起動する。
プロファイルを読み込まないシェルでは `mise exec -- <コマンド>` を使う。

## 確認

新しいターミナルで次を実行する。

```text
mise --version
node --version
java -version
pnpm --version
```

既存のnvmやCorepackなどによって別のバージョンが表示される場合は、PATHや
シェル設定を確認する。スクリプトは既存のツールをアンインストールしない。
ソースをWindowsへ移す場合は `node_modules` を引き継がず、移行先で `pnpm install` を実行する。

インストール方法は[mise公式ドキュメント](https://mise.jdx.dev/installing-mise.html)に従う。
Git、爆速CLI、認証、アプリのマイグレーションは別途行う。
