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
