# 英語学習用 WAV の生成

リポジトリ直下で、既存の Google Cloud ADC が使える環境から実行します。

```sh
python3 -m venv /tmp/manabi-tts-venv
/tmp/manabi-tts-venv/bin/python -m pip install -r tools/english_tts/requirements.txt
/tmp/manabi-tts-venv/bin/python tools/english_tts/generate.py --preflight-only
/tmp/manabi-tts-venv/bin/python tools/english_tts/generate.py
```

対象プロジェクトは `manabi-pet-tts-2026` です。事前確認には
`serviceusage.services.get` が必要です。認証情報の種類に応じた認証先と、
`serviceusage.googleapis.com` および `texttospeech.googleapis.com` に接続できる環境を使用してください。
認証情報やトークンはGitに含めません。

初期マニフェストは [samples.json](../../assets/audio/english/samples.json) です。
米国英語 `en-US-Standard-C` を0.9倍速で使います。文字には SSML の
`say-as interpret-as="characters"` を指定します。LINEAR16 の応答を
モノラル16ビットPCM WAVとして検証して保存します。

| 読み上げ | ファイル名 |
| --- | --- |
| A（文字名） | `letter_a.wav` |
| B（文字名） | `letter_b.wav` |
| C（文字名） | `letter_c.wav` |
| cat | `cat.wav` |
| apple | `apple.wav` |
| umbrella | `umbrella.wav` |

出力先は `assets/audio/english/` です。既存の有効なWAVは再利用し、APIの失敗時は停止します。
通常の実行で新規生成する上限は6件です。将来の一括生成では、項目を追加したJSONを
`--manifest` で指定し、対象件数に応じて `--limit` を明示します。

生成後は Flutter の `AudioPlayer` へ `AssetSource('audio/english/letter_a.wav')`
を渡して読み込めます。初回は A・B・C の文字名、各単語の発音を含め、端末で6音を聴取確認してください。

## Windows PowerShellで最初にcatだけ生成

リポジトリ直下で実行します。Python 3とGoogle Cloud CLIを使用します。ADCがすでに有効なら最初の2行は省略できます。
`GOOGLE_APPLICATION_CREDENTIALS` が設定されている場合は、その認証元が優先されます。

```powershell
gcloud auth application-default login
gcloud auth application-default set-quota-project manabi-pet-tts-2026

$ttsVenv = Join-Path $env:TEMP "manabi-tts-venv"
py -3 -m venv $ttsVenv
$ttsPython = Join-Path $ttsVenv "Scripts\python.exe"
& $ttsPython -m pip install -r tools\english_tts\requirements.txt
& $ttsPython tools\english_tts\generate.py --preflight-only
if ($LASTEXITCODE -ne 0) { throw 'ADC または API 有効化の確認に失敗しました。' }
& $ttsPython tools\english_tts\generate.py --clip cat --limit 1
if ($LASTEXITCODE -ne 0) { throw 'cat.wav の生成に失敗しました。' }
Start-Process .\assets\audio\english\cat.wav
```

`cat.wav` を聴いてから、次のコマンドで残り5件へ進めます。

```powershell
& $ttsPython tools\english_tts\generate.py --limit 5
```

## Windows PowerShellで全66件を生成・検証

リポジトリ直下で実行します。生成済みの6音は、先に
`assets/audio/english/` へ元のファイル名で配置してください。同じ名前の
有効なWAVは再利用するため、6件がそろっていれば新規生成は60件です。

```powershell
$ttsPython = Join-Path $env:TEMP 'manabi-tts-venv\Scripts\python.exe'
$catalog = 'tools/english_tts/catalog.json'

& $ttsPython tools/english_tts/generate.py --manifest $catalog --limit 66
if ($LASTEXITCODE -ne 0) { throw '英語音声の生成に失敗しました。' }

& $ttsPython tools/english_tts/verify.py
if ($LASTEXITCODE -ne 0) { throw '不足または不正な英語WAVがあります。' }
```

[全66件のマニフェスト](catalog.json) は A〜Z、基本単語20語、発展単語20語の順です。
生成はAPIエラーで停止します。原因を解消してから同じコマンドを再実行すると、
保存済みのWAVを使って途中から再開できます。

検証スクリプトはローカルで不足・破損・形式を確認します。
発音や実際の音声の内容は、Windows上で別途聴取してください。
