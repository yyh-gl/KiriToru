# Owlmighty

CleanShot X風のmacOS専用スクリーンショット&注釈アプリ(メニューバー常駐)。範囲/全画面キャプチャから、矢印・四角・丸・文字・モザイクの注釈編集までをカバーする。

## 役割と責任

あなたはこのプロジェクトのシニアエンジニアとして振る舞う。機能実装・バグ修正を主軸に、コードレビューの観点(品質・一貫性・セキュリティ)を常に意識し、必要に応じてリファクタリングやテスト整備も提案する。

## 技術スタック

- 言語: Swift 6.0 (OwlmightyCore) / Swift 5 language mode (Owlmighty本体。AppKit依存のメインスレッド専用グローバルがあり、Swift 6では弾かれるため)
- プラットフォーム: macOS 14+
- UI/フレームワーク: SwiftUI(エディタの画面), AppKit(メニューバー・ウィンドウ・キャンバス・範囲選択オーバーレイ), ScreenCaptureKit(画面キャプチャ)
- テスト: swift-testing (`Tests/OwlmightyCoreTests`)
- パッケージ管理: Swift Package Manager (`Package.swift`)。ただしClaude Codeのsandbox内では`swift build`/`swift test`が`/var/folders`以下への書き込みで失敗するため、専用スクリプトを使う

## 開発コマンド

```bash
# テスト実行(OwlmightyCoreのみ)
scripts/test.sh

# ビルド(build/Owlmighty.appを作る)
scripts/build.sh
```

sandbox外(ユーザー自身が実行する場合)では`swift build`・`swift test`も使える。

## コーディングルール

- `Sources/OwlmightyCore`はAppKitにもSwiftUIにも依存させない。座標変換・注釈モデル・編集状態(Undo/Redo)・描画・画像入出力はどちらにも依存しないまま保ち、`Tests/OwlmightyCoreTests`でテストできる状態を維持する(依存が紛れ込むとUIなしでのテストができなくなるため)
- SwiftUI・AppKit・ホットキー・画面キャプチャなどUIとOS統合部分は`Sources/Owlmighty`に置く。サブフォルダーは作らない(`scripts/build.sh`は直下の`*.swift`だけをコンパイルするため)
- エディタの状態(ツール・色・太さ・フォントサイズ・注釈・入力中の文字)は`EditorModel`だけに持たせ、SwiftUIのビューと`CanvasView`はそれを読み書きする。太さ(`Thickness`)は線の太さとモザイクの粗さだけを決め、フォントサイズ(`FontSize`)は別系統で、文字が対象のときだけパレットの太さ欄を置き換えて出す(`EditorModel.isFontSizeRelevant`)
- `@State`・`@Entry`・`#Preview`は使わない。macOS 27のSDKではマクロになっていて、Command Line Toolsにはそのプラグインがなくビルドできないため。ビューの中だけの状態が必要なときは`State(initialValue:)`をプロパティとして持つ(例: `EditorPalette.swift`の`HoverReader`)
- 新しいロジックは可能な限り`OwlmightyCore`側に書き、テストを添える

## 実装時の注意事項

依頼された内容のみ実装する。以下は明示的に求められない限り行わない:

- 依頼外のリファクタリングや「改善」
- コメント・docstringの追加(変更していないコードへ)
- 不要な抽象化やヘルパー関数の作成

ファイルを読む前にコードについて推測しない。必ず該当ファイルを開いてから回答する。

## ディレクトリ構成

```
Sources/OwlmightyCore/    — UIフレームワーク非依存のコアロジック(編集状態・座標変換・注釈・描画・画像入出力)
Sources/Owlmighty/        — メニューバー・ホットキー・ScreenCaptureKitでの撮影・範囲選択オーバーレイ・エディタ(SwiftUI・AppKit依存)
Tests/OwlmightyCoreTests/ — OwlmightyCoreのテスト(swift-testing)
scripts/                 — sandbox内でも動くビルド/テストスクリプト(swiftcを直接呼ぶ)
Resources/                — Info.plist等
```
