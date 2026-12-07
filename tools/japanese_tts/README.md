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
