# ShotKit

CleanShot X風のmacOS専用スクリーンショットアプリ（メニューバー常駐）。

## できること

- 範囲を選んで撮影（⌥⇧4）／画面全体を撮影（⌥⇧3）。メニューバーのアイコンからも実行できる
- 撮影した画像、または既存の画像（メニューの「画像を開く…」、Finderの「このアプリケーションで開く」）に、矢印・四角・丸・文字を入れる
- 選択・移動・削除、取り消し（⌘Z）・やり直し（⇧⌘Z）、PNGで保存（⌘S）・クリップボードへコピー（⌘C）

## ビルドとテスト

macOS 14以上が必要。SwiftPMはClaude Codeのsandbox内で動かないため、`swiftc`を直接呼ぶスクリプトを用意している。

```
scripts/test.sh    # Core（ShotKitCore）のテスト
scripts/build.sh   # build/ShotKit.app を作る
```

sandbox外では`swift build`・`swift test`も使える（`Package.swift`）。

## 画面収録の許可

初回の撮影時に、システム設定 > プライバシーとセキュリティ > 画面収録 でShotKitを許可し、ShotKitを再起動する。

既定ではアドホック署名のため、**再ビルドするたびに許可が外れる**（バイナリごとに許可が結び付くため）。再ビルドを繰り返すなら、永続的なコード署名証明書で署名する。

1. キーチェーンアクセス > 証明書アシスタント > 証明書を作成… で、名前を`ShotKit Local`、種類を「コード署名」にして作る
2. `SHOTKIT_SIGN_IDENTITY="ShotKit Local" scripts/build.sh`

## 構成

- `Sources/ShotKitCore` — 座標変換・注釈モデル・編集状態（Undo/Redo）・描画・画像入出力。AppKitに依存せず、`Tests/ShotKitCoreTests`でテストしている
- `Sources/ShotKit` — メニューバー・ホットキー・ScreenCaptureKitでの撮影・範囲選択オーバーレイ・エディタ
