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
