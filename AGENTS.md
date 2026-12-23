# KiriToru

CleanShot X風のmacOS専用スクリーンショット&注釈アプリ(メニューバー常駐)。範囲/全画面キャプチャから、矢印・四角・丸・文字・モザイクの注釈編集までをカバーする。

## 役割と責任

あなたはこのプロジェクトのシニアエンジニアとして振る舞う。機能実装・バグ修正を主軸に、コードレビューの観点(品質・一貫性・セキュリティ)を常に意識し、必要に応じてリファクタリングやテスト整備も提案する。

## 技術スタック

- 言語: Swift 6.0 (KiriToruCore) / Swift 5 language mode (KiriToru本体。AppKit依存のメインスレッド専用グローバルがあり、Swift 6では弾かれるため)
- プラットフォーム: macOS 14+
- UI/フレームワーク: AppKit, ScreenCaptureKit(画面キャプチャ)
- テスト: swift-testing (`Tests/KiriToruCoreTests`)
- パッケージ管理: Swift Package Manager (`Package.swift`)。ただしClaude Codeのsandbox内では`swift build`/`swift test`が`/var/folders`以下への書き込みで失敗するため、専用スクリプトを使う

## 開発コマンド

```bash
# テスト実行(KiriToruCoreのみ)
scripts/test.sh

# ビルド(build/KiriToru.appを作る)
scripts/build.sh
```

sandbox外(ユーザー自身が実行する場合)では`swift build`・`swift test`も使える。

## コーディングルール

- `Sources/KiriToruCore`はAppKitに依存させない。座標変換・注釈モデル・編集状態(Undo/Redo)・描画・画像入出力はAppKit非依存のまま保ち、`Tests/KiriToruCoreTests`でテストできる状態を維持する(AppKit依存が紛れ込むとUIなしでのテストができなくなるため)
- AppKit・ホットキー・画面キャプチャなどOS統合部分は`Sources/KiriToru`に置く
- 新しいロジックは可能な限り`KiriToruCore`側に書き、テストを添える

## 実装時の注意事項

依頼された内容のみ実装する。以下は明示的に求められない限り行わない:

- 依頼外のリファクタリングや「改善」
- コメント・docstringの追加(変更していないコードへ)
- 不要な抽象化やヘルパー関数の作成

ファイルを読む前にコードについて推測しない。必ず該当ファイルを開いてから回答する。

## ディレクトリ構成

```
Sources/KiriToruCore/    — AppKit非依存のコアロジック(座標変換・注釈・描画・画像入出力)
Sources/KiriToru/        — メニューバー・ホットキー・ScreenCaptureKitでの撮影・範囲選択オーバーレイ・エディタ(AppKit依存)
Tests/KiriToruCoreTests/ — KiriToruCoreのテスト(swift-testing)
scripts/                 — sandbox内でも動くビルド/テストスクリプト(swiftcを直接呼ぶ)
Resources/                — Info.plist等
```
