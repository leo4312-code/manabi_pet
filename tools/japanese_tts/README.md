# 日本語読み上げのお試し生成

対象は「あ・い・う・え・お」です。既存の英語生成ツールに
`--language ja-JP` を指定すると、[日本語マニフェスト](samples.json)と
`assets/audio/japanese_tts/` を使います。英語の生成設定は従来どおりです。
ひらがなは一文字ずつ通常の日本語テキストとして渡します。音声は
`ja-JP-Standard-A`、0.9倍速、LINEAR16 WAVです。

## Windows PowerShell

リポジトリ直下で、前回の英語生成で使ったPython仮想環境とADCを使用します。

```powershell
$ttsPython = Join-Path $env:TEMP 'manabi-tts-venv\Scripts\python.exe'
& $ttsPython tools\english_tts\generate.py --language ja-JP --limit 5
if ($LASTEXITCODE -ne 0) { throw '日本語音声の生成に失敗しました。' }

& $ttsPython tools\japanese_tts\compare.py --output "$env:TEMP\manabi-tts-comparison.csv"
if ($LASTEXITCODE -ne 0) { throw '比較対象の不足または読み込みエラーがあります。' }
Start-Process "$env:TEMP\manabi-tts-comparison.csv"
```

同名の有効なWAVは再利用します。新しい音源はFlutterに登録していないため、
アプリでは従来のひらがな音声が再生されます。対象を増やす場合は日本語の
マニフェストに一文字ずつ追加し、必要な件数を実行上限で指定します。

## 比較結果の読み方

同じファイル名の旧日本語音声、候補の日本語音声、フォルダ内の英語音声を
読み込み、サンプルレート、全体の長さ、ピーク、全体と有音区間のRMS、
先頭・末尾・途中の無音、クリップしたサンプル数を比較します。
既定では10ミリ秒単位でRMSが −45 dBFS 未満の区間を無音とみなします。
空欄の有音RMSはしきい値以上の区間がないことを示します。
測定値は元WAVの値で、アプリで設定する再生音量は反映しません。

日本語の発音・声質、英語へ切り替えた際の聞こえ方は端末で聴いて確認してください。
音量の正規化や、既存ファイルの差し替えは、この手順には含まれません。

## 速度・音量・無音の比較（Windows PowerShell）

Aは既存の0.9倍速、Bは新規の0.8倍速、CはBにローカル調整したものです。
各フォルダのファイル名は `a.wav`、`i.wav`、`u.wav`、`e.wav`、`o.wav` です。
既存のAをWindowsの `assets/audio/japanese_tts/` に配置した状態で実行します。

| 条件 | フォルダ |
| --- | --- |
| A 0.9倍速・未調整 | `assets/audio/japanese_tts/` |
| B 0.8倍速・未調整 | `assets/audio/japanese_tts_08/` |
| C 0.8倍速・調整済み | `assets/audio/japanese_tts_08_adjusted/` |

```powershell
$ttsPython = Join-Path $env:TEMP 'manabi-tts-venv\Scripts\python.exe'
$b = 'assets/audio/japanese_tts_08'
$c = 'assets/audio/japanese_tts_08_adjusted'
$report = Join-Path $env:TEMP 'manabi-tts-abc.csv'

& $ttsPython tools/english_tts/generate.py --language ja-JP --speaking-rate 0.8 --output $b --limit 5
if ($LASTEXITCODE -ne 0) { throw 'B の生成に失敗しました。' }
& $ttsPython tools/japanese_tts/adjust.py --input $b --output $c
if ($LASTEXITCODE -ne 0) { throw 'C の調整に失敗しました。' }
& $ttsPython tools/japanese_tts/compare.py --slow $b --adjusted $c --output $report
if ($LASTEXITCODE -ne 0) { throw '比較結果に不足・読み込みエラー・C のクリッピングがあります。' }
Start-Process $report
```

Cの既定値は英語の有音RMSの中央値、ピーク上限 −1 dBFS、前25 ms・後125 msです。
`--offset-db -2` は英語の中央値より2 dB控えめにし、
`--target-dbfs -24` は基準を直接指定します。ピーク上限と最大増幅を守るため、
実際のRMSが目標より低くなる場合があります。サンプルレートは維持されます。
各クリップに一つのゲインを適用し、コンプレッサーは使いません。

先頭・末尾は計測しきい値より15 dB低い境界を探し、前後に余裕を残したうえで
短いフェードを無音側に適用します。音の減衰を保護する余裕が優先されるため、
目安より無音が長いことがあります。音の途中は切りません。
再調整するときは、新しい `--output` を指定して比較CSVの `--adjusted` も合わせます。

同じ端末・音量で、各文字を A→B→C の順に試聴します。AとBで発音・速度、
BとCで音量差・頭や語尾の欠け・クリック音を確認してください。
続けて英語の `letter_a.wav` などを聴き、切り替え時の音量差を確かめます。
CSVではサンプルレート、長さ、ピーク、有音RMS、前後無音、クリップ数を比較できます。

オフラインの処理テストは `python -m unittest discover -s tools/japanese_tts -p 'test_*.py'` で実行できます。

## 清音46文字をWindowsで生成・調整・検証

[46文字マニフェスト](catalog.json) は既存のひらがなWAVと同じファイル名を使います。
0.8倍速の原音は `assets/audio/japanese_tts_08_full/` に、
調整後は `assets/audio/japanese_tts_08_full_adjusted/` に保存します。
初回の5音を再利用したい場合は、0.8倍速の**未調整**WAVだけを原音フォルダへ
配置してから生成します。調整済み・0.9倍速の音声はこのフォルダに入れません。

```powershell
$ttsPython = Join-Path $env:TEMP 'manabi-tts-venv\Scripts\python.exe'
$catalog = 'tools/japanese_tts/catalog.json'
$raw = 'assets/audio/japanese_tts_08_full'
$adjusted = 'assets/audio/japanese_tts_08_full_adjusted'
$report = Join-Path $env:TEMP 'manabi-kana46.csv'

& $ttsPython tools/english_tts/generate.py --language ja-JP --manifest $catalog --speaking-rate 0.8 --output $raw --limit 46
if ($LASTEXITCODE -ne 0) { throw '清音の生成に失敗しました。' }

& $ttsPython tools/japanese_tts/adjust.py --manifest $catalog --input $raw --output $adjusted
if ($LASTEXITCODE -ne 0) { throw '清音の調整に失敗しました。' }

& $ttsPython tools/japanese_tts/verify.py --manifest $catalog --raw $raw --adjusted $adjusted --output $report
if ($LASTEXITCODE -ne 0) { throw 'WAVの検証に失敗しました。' }
```

成功時は `46/46 kana verified (92 WAV files)` と表示されます。
調整は英語WAVの有音RMS中央値、先頭25 ms・末尾125 msを目標にし、
ピークを −1 dBFS 以下に抑えます。余韻の保護を優先するため、
実測の無音長は目標からずれることがあります。
CSVには各文字の原音・調整版のサンプルレート、長さ、ピーク、
有音RMS、前後の無音、クリップ数を記録します。

### 重点試聴

同じ端末・音量で、各ファイルを原音→調整版の順に聴きます。
初回の採用判断には、必要に応じて既存のひらがな音声も聴き比べます。

| 文字 | ファイル | 確認する箇所 |
| --- | --- | --- |
| し | `shi.wav` | 最初の息の音と、その後の「い」に近い響きが聞こえる |
| ち | `chi.wav` | 「し」と聞き分けられ、最初の音が欠けていない |
| つ | `tsu.wav` | 「す」と聞き分けられ、最初の音が欠けていない |
| ふ | `fu.wav` | 弱い息の音と語尾の余韻が残る |
| を | `wo.wav` | 現代日本語で一般的な「お」と同じ発音に聞こえ、余計な音がない |
| ん | `n.wav` | 鼻音だけが聞こえ、余計な母音や無音のみの出力になっていない |

```powershell
foreach ($file in 'shi','chi','tsu','fu','wo','n') {
    Write-Host "$file 原音"
    (New-Object System.Media.SoundPlayer (Join-Path $raw "$file.wav")).PlaySync()
    Write-Host "$file 調整版"
    (New-Object System.Media.SoundPlayer (Join-Path $adjusted "$file.wav")).PlaySync()
}
```

発音は聴取して最終判断します。両フォルダはFlutterの既存音声とは独立しています。

## クリッピングした「た」を1件だけ再生成

Windows PowerShellで、リポジトリ直下から実行します。元の46音は保持し、
別の一時ディレクトリに「た」だけを −3 dB で生成します。

```powershell
$ttsPython = Join-Path $env:TEMP 'manabi-tts-venv\Scripts\python.exe'
$catalog = 'tools/japanese_tts/catalog.json'
$raw = 'assets/audio/japanese_tts_08_full'
$trial = Join-Path $env:TEMP ('manabi-ta-minus3-' + [guid]::NewGuid())

& $ttsPython tools/english_tts/generate.py --language ja-JP --manifest $catalog --clip ta --speaking-rate 0.8 --volume-gain-db -3 --output $trial --limit 1
if ($LASTEXITCODE -ne 0) { throw 'た の再生成に失敗しました。' }

& $ttsPython tools/japanese_tts/verify.py --manifest $catalog --clip ta --raw-only --raw $trial --output (Join-Path $trial 'ta-metrics.csv')
if ($LASTEXITCODE -ne 0) { throw '再生成した た の品質検証に失敗しました。' }

(New-Object System.Media.SoundPlayer (Resolve-Path (Join-Path $raw 'ta.wav')).Path).PlaySync()
(New-Object System.Media.SoundPlayer (Join-Path $trial 'ta.wav')).PlaySync()
```

CSVで `clipped_samples` が0であることを確認し、原音と候補を聴いて
「た」の発音と語尾が自然か判断します。候補が適切と確認できた場合だけ、
以下を同じPowerShellで実行します。元の `ta.wav` は保持し、候補を採用した
原音セットを新しいフォルダに作ります。

```powershell
$approved = Join-Path $env:TEMP ('manabi-kana-approved-' + [guid]::NewGuid())
$adjusted = 'assets/audio/japanese_tts_08_full_adjusted'
New-Item -ItemType Directory -Path $approved -ErrorAction Stop | Out-Null
Get-ChildItem $raw -Filter '*.wav' -File | Where-Object Name -ne 'ta.wav' |
  Copy-Item -Destination $approved -ErrorAction Stop
Copy-Item (Join-Path $trial 'ta.wav') -Destination $approved -ErrorAction Stop

& $ttsPython tools/japanese_tts/verify.py --manifest $catalog --raw-only --raw $approved
if ($LASTEXITCODE -ne 0) { throw '原音46件の品質検証に失敗しました。' }

& $ttsPython tools/japanese_tts/adjust.py --manifest $catalog --input $approved --output $adjusted --resume
if ($LASTEXITCODE -ne 0) { throw '一部の調整に失敗しました。対象ファイルと理由を確認してください。' }

& $ttsPython tools/japanese_tts/verify.py --manifest $catalog --raw $approved --adjusted $adjusted --output "$env:TEMP/manabi-kana46-repaired.csv"
if ($LASTEXITCODE -ne 0) { throw '原音と調整済みWAVの最終検証に失敗しました。' }
```

調整中に失敗した場合も、正常なファイルは保存します。失敗したファイル名・
文字・理由と件数を表示し、終了コードは失敗になります。`--resume` は現在の
入力・設定から計算した結果とバイト単位で一致する既存ファイルのみを再利用します。
既存ファイルの内容が異なる場合は、新しい出力フォルダを指定してください。

## Flutterの試聴ビルド（既存音源と比較）

検証済みの調整済みWAV46件を
`assets/audio/japanese_tts_08_full_adjusted/` に置きます。
原音やCSVはこのフォルダに入れません。
旧音源 `assets/audio/hiragana/` と、旧音源専用の音量補正は保持します。

```powershell
$ttsPython = Join-Path $env:TEMP 'manabi-tts-venv\Scripts\python.exe'
& $ttsPython tools/japanese_tts/verify.py --raw $approved --adjusted assets/audio/japanese_tts_08_full_adjusted
if ($LASTEXITCODE -ne 0) { throw '46音がそろっているか確認してください。' }

flutter build web --release --dart-define=MANABI_KANA_TTS=true
```

`$approved` は「た」の候補を採用した品質検証済みの原音セットです。
新音源を使うのは、このフラグが有効で、46ファイルがすべて
Flutterのアセットに含まれる場合です。欠けている場合は、全問で旧音源を使います。
新音源は調整済みのWAVを等倍の再生ゲインで使います。切り戻す場合は
フラグを外すか `--dart-define=MANABI_KANA_TTS=false` で再ビルドします。

iPad Safariでは、LV1〜LV3で行を選び、問題の文字と音を照合します。
特に「し・ち・つ・ふ・を・ん」の聞き分けと語尾、学習BGMと英語音声に
切り替えたときの音量、連続再生・画面を閉じた際の停止を確認します。
無料版は「あ行」を利用でき、全行の確認には完全版または家族テスト版を使います。
