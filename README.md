# macOS Finder用ツール

- [macOS Finder用ツール](#macos-finder用ツール)
  - [1. インストール](#1-インストール)
  - [2. 利用可能なツール](#2-利用可能なツール)
    - [2.1. NewText.app](#21-newtextapp)
    - [2.2. NewMD.app](#22-newmdapp)
    - [2.3. NewTerminal.app](#23-newterminalapp)
    - [2.4. FinderZIP.app](#24-finderzipapp)
      - [必要なコマンド](#必要なコマンド)
      - [圧縮ファイル名について](#圧縮ファイル名について)
      - [Windowsでの文字化け問題について](#windowsでの文字化け問題について)
      - [ZipCrypto形式, AES256形式](#zipcrypto形式-aes256形式)
    - [2.5. NewVSCode.app](#25-newvscodeapp)
      - [必要なアプリケーション](#必要なアプリケーション)
    - [2.6. AnyToPDF.app](#26-anytopdfapp)
      - [必要なコマンド](#必要なコマンド-1)
    - [2.6. Shlink.app](#26-shlinkapp)
      - [必要なコマンド](#必要なコマンド-2)
      - [画質・品質レベル](#画質品質レベル)


Finderのツールバーに配置して使用するためのツール群です。以下のアプリケーションがあります。

- **NewText.app**:     空のテキストファイルを作成する
- **NewMD.app**:       空のMarkdownファイルを作成する
- **NewTerminal.app**: 現在のディレクトリで Terminal を起動する
- **FinderZIP.app**:   パスワード無/有のZIP/7zファイルを作成する
- **NewVSCode.app**:   指定したファイルを VS-Codeで開く
- **AnyToPDF.app**:    様々なファイル (テキスト,MD,画像,Word,PPT等) を一括でPDFに変換する
- **Shlink.app**:      様々なファイル (Word,PPT,ZIP,PDF,画像,動画) のサイズを一括で小さくする

### 作業の進捗

FinderZIP、AnyToPDF、Shlink は処理中に共通の進捗ウィンドウを表示します。バーは選択した項目のうち処理を終えた件数を示し、スキップと失敗も含みます。ファイル名にポインタを重ねるとパスを確認できます。

- **Shlink** は ZIP や Word・PowerPoint を展開すると、内部の項目を親の下に追加します。内部の処理結果と、最終ファイルが小さくなって保存されたかどうかは個別に表示します。
- **AnyToPDF** は未対応形式を「スキップ」、変換エラーを「失敗」と表示します。
- **FinderZIP** は圧縮コマンドが報告する処理対象を表示します。フォルダは選択した単位で1件と数えます。圧縮ツールの出力タイミングによって、表示が遅れることがあります。

ウィンドウを閉じても処理は続きます。Shlink は起動時に縮小ツールを確認し、不足があれば画面にインストール手順を表示します。「理由」列にはツールの不足、未対応形式、縮小効果がない場合の変換前後のサイズなどを表示します。長い理由はポインタを重ねると全文を確認できます。Shlink で警告やスキップがあった場合や、各アプリで失敗があった場合は、結果を確認してから閉じてください。それ以外は終了後3秒で閉じます。

以下のようにFinderにTerminalを開くボタンや、空のテキストファイルを作成するボタンを追加できます。

<img src="https://github.com/n-ando/FinderTools/blob/main/figs/findertool_example.png" width=800>


## 1. インストール

### 1.1 Homebrew
Homebrew の Tap を使ってインストールするのが最も簡単です。Homebrew をインストールしていない場合は、以下のページの手順に従って Homebrew をインストールしてください。このツールを動作させるためにも Homebrew でインストールするいくつかのコマンドが必要になります。

- Homebrew: https://sites.google.com/view/homebrewsh/homebrew

Homebrewが入っている状態で、以下の手順で FindrTools をインストールします。

```shell
# 1. tap を追加(初回のみ)
$ brew tap n-ando/findertools

# 2. tap を信頼する(Homebrew のバージョンによっては要求されます)
$ brew trust n-ando/findertools

# 3. cask をインストール
$ brew install --cask findertools
```

FinderTools の Cask は、次のパッケージを依存関係としてインストールします。

| アプリ | Formula | Cask |
|---|---|---|
| NewText、NewMD、NewTerminal | macOS 標準機能のみ | — |
| FinderZIP | sevenzip、python3 | — |
| NewVSCode | — | visual-studio-code |
| AnyToPDF | pandoc | mactex |
| Shlink | ffmpeg、ghostscript、imagemagick | — |

Microsoft Office は自動インストールされません。AnyToPDF で Word 文書を PDF に変換するには Microsoft Word、PowerPoint 資料を変換するには Microsoft PowerPoint を別途ご用意ください。Shlink での縮小にはどちらも不要です。

MacTeX は BasicTeX・MacTeX No GUI と競合します。既存の環境をそのまま使用する場合は、DMG からアプリを直接コピーする方法もあります。

以上のコマンドで、アプリケーションが以下のディレクトリにインストールされます。

| インストールディレクトリ           | アプリの種類      |
|--------------------------------|-----------------|
| /Applications/FinderTools      | 通常版アプリ      |
| /Applications/FinderTools_dark | ダークテーマアプリ | 

### 1.2 ソースからインストール
GitHub から clone するなどして取得したソースから、アプリケーションをビルドします。

```shell
# 1. GitHub からソースコードをクローン
$ git clone https://github.com/n-ando/FinderTools

# 2. 作成された FinderTools に移動
$ cd FinderTools

# 3. アプリをビルド
$ make
# apps ディレクトリの下に .app アプリケーションが生成される。
```

apps ディレクトリの下に、.app ファイルが生成されるので、/Applications (アプリケーション) ディレクトリの下にコピーしてください。

ビルドには Xcode（actool、Swift コンパイラ）と Python 3 を使用します。3アプリはビルド時に各 `src/workflow` のスクリプトを Automator テンプレートに反映します。共通の `Progress/` からビルドした独立プロセス `FinderProgress`（macOS 14 以降、Apple Silicon / Intel）を各テーマの `Contents/Helpers` に組み込み、署名します。Homebrew Cask でのアプリ配置は従来どおりで、GUI 用の追加インストールは不要です。

実行ごとに専用の一時ファイルを使い、イベント種別・項目番号・内容（パス、理由、警告など）を NUL 区切りで渡します。パスワードは書き込みません。GUI の終了後に起動側がファイルを削除します。`make test-progress` で状態遷移、ZIP 作成、入れ子の縮小処理、PDF 変換のテストを実行できます。

### 1.3 アプリの種類
なお、appファイルは、アイコンの色によってライトテーマ（通常テーマ）とダークテーマ用に分かれています。

- <アプリ名>_dark.app: ダークテーマ用アプリ
- <アプリ名>_light.app: ライトテーマ用アプリ

システムの画面テーマ (外観モード) は、設定画面の「設定」>「外観」以下の
- 「外観モード」
- 「アイコンのウィジェットのスタイル」

で変更できます。

Tahoe以降のアプリケーションでは、外観テーマ (アイコンスタイル) に連動した デフォルト(ライト)/ダーク/モノクロ に対応したアイコンを設定することができます。

それぞれのアプリケーションには、以下のデザイのアイコンが設定されています。

| アプリ\アイコン | デフォルト(ライト) | ダーク | クリア |
|---------------|-----------------|-------|-------|
| Light         | Light | Dark | モノクロ |
| Dark          | Dark  | Dark | モノクロ | 

_light.app のライトテーマ用アプリは、デフォルト (ライト) テーマとダークテーマの両方のデザインのアイコンが含まれています。
_dark.app のダークテーマ用のアプリは、デフォルトテーマとダークテーマの両方にダークテーマのアイコンのみ含まれています。

画面のテーマとアイコンは設定で独立に指定できます。ダークテーマだが、アイコンデザインはデフォルト (ライト) を使いたい場合は、_dark.app を使用してください。


### 1.4 Finderツールバーへの配置

Finderで /Applications (アプリケーション) を開き、Commandキーを押しながら、Finderのツールバーにドラッグ&ドロップして、好きな位置へ配置します。

<img src="https://github.com/n-ando/FinderTools/blob/main/figs/command_drug.png" width=800>


## 2. 利用可能なツール

### 2.1. NewText.app
<img src="https://github.com/n-ando/FinderTools/blob/main/NewText/src/icon/light/master_1024.png" width=32>

現在開いているフォルダに空のテキストファイルを作成するボタン。
ファイル名は自動で **年(二桁)月日_.txt** となります。

### 2.2. NewMD.app
<img src="https://github.com/n-ando/FinderTools/blob/main/NewMD/src/icon/light/master_1024.png" width=32>

現在開いているフォルダに空のMarkdownファイルを作成するボタン。
ファイル名は自動で **年(二桁)月日_.md** となります。

### 2.3. NewTerminal.app
<img src="https://github.com/n-ando/FinderTools/blob/main/NewTerminal/src/icon/light/master_1024.png" width=32>

現在開いているフォルダをカレントディレクトリとして Terminal アプリを開くボタン。

### 2.4. FinderZIP.app
<img src="https://github.com/n-ando/FinderTools/blob/main/FinderZIP/src/icon/light/master_1024.png" width=32>

選択したファイルをZIPで圧縮するボタン。パスワード付きZIPも作成可能。

#### 必要なコマンド

- 7zip (sevenzip) または p7zip
  - sevenzip: 本家の7zip
  - p7zip: Unix/macOS 向け移植版・派生版

以下のようにインストールします。

```shell
% brew install sevenzip
または
% brew install p7zip
```

#### 圧縮ファイル名について
圧縮ファイルは、現在のディレクトリに、**Archive_<日付>.zip** または **Archive_<日付>_encripted.zip** というファイル名で圧縮ファイルが作成されます。フォルダが1個のみ選択されている場合は、**<フォルダ名>.zip** というファイル名で圧縮ファイルが作成されます。

#### Windowsでの文字化け問題について
デフォルトでは内蔵のzipコマンドもしくは <a href="https://brew.sh/ja/">Homebrew</a> のzipコマンドが使用されますが、これらのコマンドで圧縮したZIPファイルは、Windowsで展開すると文字化けする問題が知られています。
Homebrewで p7zip (7zコマンド) をインストールすることにより、この問題を回避できます。7zコマンドがHomebrewでインストールされていると、7zコマンドが優先的に使用され、ZIP形式、7z形式のいずれかで圧縮ができるようになります。

#### ZipCrypto形式, AES256形式
7zコマンドでZIPファイルを作成すると、デフォルトではWindowsの標準機能では展開できない **AES256形式** で圧縮されます。展開するにはWindows側に<a href="https://7-zip.opensource.jp/">7-Zip</a>等、AES256形式に対応したアプリケーションをインストールする必要があります。
なお、本アプリケーションでは、Windowsでも展開できるように **ZipCrypto形式** で圧縮するようになっていますが、ZipCrypto形式はセキュリティ的に脆弱でパスワードを容易に推定できることが知られており、セキュリティを考慮する必要がファイルの場合は別途直接7zコマンドで圧縮することを推奨します。

### 2.5. NewVSCode.app
<img src="https://github.com/n-ando/FinderTools/blob/main/NewVSCode/src/icon/light/master_1024.png" width=32>

選択したファイルをVS-Codeの新規ウインドウで開くボタン。
既存のウィンドウがどこにあっても、現在のデスクトップ上でVS-Codeを開きます。

#### 必要なアプリケーション

- Visual Studio Code: https://code.visualstudio.com/

VS Codeは homebrew を使って以下のようにインストールすることもできます。

```shell
% brew install visual-studio-code
```

### 2.6. AnyToPDF.app
<img src="https://github.com/n-ando/FinderTools/blob/main/AnyToPDF/src/icon/light/master_1024.png" width=32>

選択したファイルをPDFに変換するボタン。
対応ファイルは、
- Wordファイル : {"doc", "docx"}
- PowerPointファイル : {"ppt", "pptx"}
- テキストファイル : {"txt"}
- Markdownファイル : {"md", "markdown"}
- 画像ファイル : {"png", "jpg", "jpeg", "gif", "tif", "tiff", "bmp", "heic", "webp"}

#### 必要なコマンド

- Word: Microsoft Word
- PowerPoint: Microsoft PowerPoint
- Text: cupsfilter (macOS標準)
- Markdown: pandoc, mactex
- 画像ファイル: cupsfilter (macOS標準)

pandoc, mactexについては、以下のコマンドであらかじめインストールしておいてください。

```shell
% brew install mactex pandoc
```

### 2.6. Shlink.app
<img src="https://github.com/n-ando/FinderTools/blob/main/Shlink/src/icon/light/master_1024.png" width=32>

選択したファイルのファイルサイズを縮小するボタン。
以下の Word, PowerPoint, ZIP, PDF, 画像、動画ファイルを縮小することができます。

- Wordファイル : docx
- PowerPointファイル : pptx
- ZIPファイル: zip
- PDFファイル : pdf
- 画像ファイル : jpg, jpeg, png, gif, tif, tiff, bmp, webp, heic, heif, avif, jp2, j2k
- 動画ファイル : mp4, m4v, mov, mkv, avi, webm, wmv, mpg, mpeg, 3gp, 3g2, flv, mts, m2ts, ts 

Word, PowerPoint, ZIPについては、内包する画像ファイルや動画ファイルを縮小してファイルサイズを縮小します。

#### 必要なコマンド

- Word: 不要, Wordファイルを展開して個別に画像等を圧縮
- PowerPoint: 不要, PowerPointファイルを展開して個別に画像等を圧縮
- ZIP: zip/unzip (macOS標準)
- PDF: gs (ghostscript)
- 画像ファイル: ImageMagick
- 動画ファイル: ffmpeg

依存関係を定義した新しい Cask からインストールすると、Homebrew が次の3つのツールを自動で導入します。以前の Cask や DMG から直接インストールした場合は、Shlink が案内する不足分だけを追加できます。3つとも必要な場合は次のコマンドを実行してください。

```shell
% brew install imagemagick ghostscript ffmpeg
```

#### 画質・品質レベル
以下の4段階から、圧縮レベルを選択して、圧縮を行います。

| プリセット名  |       PDF等         |       画像         |   動画   |
|-------------|---------------------|--------------------|---------|
| **screen**  | 低画質・最小サイズ     | サイズ:1024, 品質:60 | w720    |
| **ebook**   | 中程度, 画面閲覧用    | サイズ:1280, 品質:70 | w1080   |
| **printer** | 高品質, 通常印刷用    | サイズ:1920, 品質:80 | w1440   |
| **prepress**| 最高品質, 高品質印刷用 | サイズ:2560, 品質:90 | 元サイズ |

画像サイズは縦横のサイズのうち、そのサイズを超えた場合はリサイズします。
品質は、ImageMagic の品質レベル値です。





## Homebrew 配布用 Cask の更新

1. リリースタグ（例 `v1.2.3`）の付いたクリーンな状態で `make dmg` を実行します。`dist/FinderTools-v1.2.3.dmg` と、その SHA-256、アプリ一覧、全アプリの依存関係を含む `dist/findertools.rb` が生成されます。
2. タグ用リリースワークフローでは、DMG と Cask を同じリリースに添付します。手動ビルド時は両方がビルド成果物に含まれます。
3. DMG の公開後、生成した `findertools.rb` を配布用 Tap の `Casks/findertools.rb` に反映します。Tap は別管理です。ローカルの作業中ビルドでは URL にコミット情報などが含まれるため、そのまま配布には使用しないでください。

依存関係は [Homebrew の depends_on](https://docs.brew.sh/Cask-Cookbook#depends_on-formula) で宣言しています。アプリ自身がパッケージをインストールすることはありません。
