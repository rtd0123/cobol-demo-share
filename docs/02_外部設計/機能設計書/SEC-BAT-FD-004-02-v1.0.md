# 税務計算処理 機能設計書（第2分冊：処理詳細・エラー処理・実行条件）

| 項目 | 内容 |
|-----|------|
| ドキュメントID | SEC-BAT-FD-004-02 |
| ドキュメント名 | 税務計算処理 機能設計書（第2分冊） |
| システム名 | 証券基幹システム |
| サブシステム名 | 夜間バッチサブシステム |
| 作成日 | 1990年04月01日 |
| 作成者 | 田中 一郎　システム開発部 第一開発課 |
| 承認者 | 鈴木 部長　システム開発部長 |
| 版数 | v1.0 |
| 機密区分 | 社外秘 |

## 改訂履歴

| 版数 | 改訂日 | 変更内容 | 変更者 |
|-----|-------|---------|-------|
| v1.0 | 1990年04月01日 | 初版作成 | 田中 一郎 |

---

## 第5章 処理詳細

### 5.1 ステップ1：初期処理

#### 5.1.1 処理

```
(1) パラメータファイル読込
    NBATPRM ファイルをオープンし、先頭レコードを読み込む
    WS-PROC-DATE  ← パラメータ処理日付
    WS-MONTH-END  ← 月末フラグ
    WS-YEAR-END   ← 年度末フラグ
    NBATPRM ファイルをクローズする

(2) 処理日付確認
    WS-PROC-DATE の形式・値域チェック
    → 不正の場合：E001 → RC=12 処理中断
    DB2 T_BIZDAY で営業日確認
    → 非営業日の場合：E002 → RC=12 処理中断

(3) 各ファイルオープン
    PLREAL   （INPUT）  → 失敗時：E003 → RC=12 処理中断
    COMREAL  （INPUT）  → 失敗時：E004 → RC=12 処理中断
    CUSTMST  （INPUT）  → 失敗時：E005 → RC=12 処理中断
    WITHCUMY （I-O）    → 失敗時：E006 → RC=12 処理中断
    TAXREAL  （OUTPUT） → 失敗時：E007 → RC=12 処理中断
    TAXERR   （OUTPUT） → 失敗時：E008 → RC=12 処理中断
    NBAT040L （OUTPUT） → 失敗時：E009 → RC=12 処理中断
    SELLWRK  （OUTPUT） → 失敗時：E009 → RC=12 処理中断
    PLWRK    （OUTPUT） → 失敗時：E009 → RC=12 処理中断

(4) カウンタ初期化
    WS-CNT-CUST-IN       ← 0（処理対象顧客数）
    WS-CNT-TAX-OUT       ← 0（税務計算結果出力件数）
    WS-CNT-ERR           ← 0（エラー件数）
    WS-AMT-SELL-TOTAL    ← 0（売付金額合計）
    WS-AMT-WITH-TOTAL    ← 0（源泉徴収税額合計）
    WS-AMT-ACTUAL-TOTAL  ← 0（実際の譲渡益税額合計：参考値）
```

---

### 5.2 ステップ2：顧客マスタ読込（口座種別確認用）

#### 5.2.1 処理

```
WS-CUST-TBL-CNT ← 0 に初期化する

CUSTMST ファイルを先頭から全件読み込む
    読込ループ：
        CUSTMST レコードを1件読み込む
        → EOF の場合：ループ終了
        → 読込エラーの場合：E010 顧客マスタ読込エラー → RC=12 処理中断

        【源泉徴収選択口座の抽出】
        CUSTMST-ACCT-TYPE（口座種別）= '2'（源泉徴収選択口座）の場合のみ：
            WS-CUST-TBL-CNT を +1 する
            WS-CUST-TBL-CNT が 500,000 を超えた場合：
                → E011 顧客マスタ件数超過エラー → RC=12 処理中断

            WS-CUST-TBL（WS-CUST-TBL-CNT）に以下を格納する
                WS-CUST-CODE（I）      ← CUSTMST-CUST-CODE（顧客コード）
                WS-CUST-ACCT-TYPE（I） ← CUSTMST-ACCT-TYPE（口座種別）

    ループ終了後：
        WS-CUST-TBL-CNT 件の源泉徴収選択口座をメモリテーブルに展開完了
        処理ログに展開件数を出力する

WS-CUST-TBL-CNT = 0 の場合：
    処理ログに「源泉徴収選択口座が0件」を出力する
    ※ 0件でも処理は継続する（エラーではない）
```

---

### 5.3 ステップ3：売付約定金額の顧客別集計

#### 5.3.1 処理

```
COMREAL ファイルを先頭から全件読み込む

集計作業領域を初期化する
    WS-PREV-CUST-CODE2  ← SPACES
    WS-AGG-SELL-AMT     ← 0
    WS-AGG-SELL-CNT     ← 0

読込ループ：
    COMREAL レコードを1件読み込む
    → EOF の場合：
        最終グループの集計結果を SELLWRK へ書き出す
        ループ終了
    → 読込エラーの場合：E012 手数料計算結果読込エラー → RC=12 処理中断

    【売付約定のみ抽出】
    COMREAL-BAIBAI-KBN（売買区分）≠ '2'（売付）の場合：スキップ

    【グループブレーク判定（顧客コード単位）】
    COMREAL-CUST-CODE ≠ WS-PREV-CUST-CODE2 の場合（初回を除く）：
        集計結果を SELLWRK ファイルへ書き出す
            SELLWRK-CUST-CODE    ← WS-PREV-CUST-CODE2
            SELLWRK-SELL-AMT     ← WS-AGG-SELL-AMT
            SELLWRK-SELL-CNT     ← WS-AGG-SELL-CNT
            → 書出しエラーの場合：E013 → RC=12 処理中断
        集計作業領域をゼロクリアする

    集計作業領域を更新する
        WS-AGG-SELL-AMT ← WS-AGG-SELL-AMT + COMREAL-YAKJ-AMT
        WS-AGG-SELL-CNT ← WS-AGG-SELL-CNT + 1
    WS-PREV-CUST-CODE2 ← COMREAL-CUST-CODE

SELLWRK ファイルをソートする（顧客コード昇順）
    → ソートエラーの場合：E014 → RC=12 処理中断
```

---

### 5.4 ステップ4：実現損益の顧客別集計

#### 5.4.1 処理

```
PLREAL ファイルを先頭から全件読み込む

集計作業領域を初期化する
    WS-PREV-CUST-CODE3  ← SPACES
    WS-AGG-PL-AMT       ← 0
    WS-AGG-PL-GAIN      ← 0
    WS-AGG-PL-LOSS      ← 0

読込ループ：
    PLREAL レコードを1件読み込む
    → EOF の場合：
        最終グループの集計結果を PLWRK へ書き出す
        ループ終了
    → 読込エラーの場合：E015 実現損益結果読込エラー → RC=12 処理中断

    【グループブレーク判定（顧客コード単位）】
    PLREAL-CUST-CODE ≠ WS-PREV-CUST-CODE3 の場合（初回を除く）：
        集計結果を PLWRK ファイルへ書き出す
            PLWRK-CUST-CODE    ← WS-PREV-CUST-CODE3
            PLWRK-PL-AMT       ← WS-AGG-PL-AMT
            PLWRK-PL-GAIN      ← WS-AGG-PL-GAIN
            PLWRK-PL-LOSS      ← WS-AGG-PL-LOSS
            → 書出しエラーの場合：E016 → RC=12 処理中断
        集計作業領域をゼロクリアする

    集計作業領域を更新する
        WS-AGG-PL-AMT  ← WS-AGG-PL-AMT + PLREAL-PL-AMT
        PLREAL-PL-KBN = '1'（売却益）の場合：
            WS-AGG-PL-GAIN ← WS-AGG-PL-GAIN + PLREAL-PL-AMT
        PLREAL-PL-KBN = '2'（売却損）の場合：
            WS-AGG-PL-LOSS ← WS-AGG-PL-LOSS + PLREAL-PL-AMT（絶対値）
    WS-PREV-CUST-CODE3 ← PLREAL-CUST-CODE

PLWRK ファイルをソートする（顧客コード昇順）
    → ソートエラーの場合：E017 → RC=12 処理中断
```

---

### 5.5 ステップ5：源泉徴収税額の計算

#### 5.5.1 処理

```
SELLWRK ファイルをオープンする（INPUT）
PLWRK ファイルをオープンする（INPUT）

SELLWRK の先頭レコードを読み込む
    → EOF の場合：WS-SELLWRK-EOF ← '1'
PLWRK の先頭レコードを読み込む
    → EOF の場合：WS-PLWRK-EOF ← '1'

【マッチングループ】
WS-SELLWRK-EOF = '1' の場合：ループ終了

    【口座種別チェック】
    WS-CUST-TBL から SELLWRK-CUST-CODE を検索する
    → 見つからない場合（一般口座）：
        SELLWRK の次レコードを読み込む
        次のループへ

    → 見つかった場合（源泉徴収選択口座）：

        【実現損益の取得（マッチング）】
        WS-PLWRK-EOF = '0' かつ
        PLWRK-CUST-CODE = SELLWRK-CUST-CODE の場合：
            WS-PL-AMT-TOTAL ← PLWRK-PL-AMT
            PLWRK の次レコードを読み込む
        それ以外の場合：
            WS-PL-AMT-TOTAL ← 0（実現損益なし）

        【源泉徴収税額の計算】
        WS-SELL-AMT-TOTAL ← SELLWRK-SELL-AMT

        WS-WITHHOLDING-TAX ← WS-SELL-AMT-TOTAL × 3 ÷ 1000
            ※ 円未満切り捨て

        【実際の譲渡益税額の計算（参考値）】
        WS-PL-AMT-TOTAL > 0 の場合：
            WS-ACTUAL-TAX ← WS-PL-AMT-TOTAL × 105 ÷ 10000
                ※ 円未満切り捨て
        WS-PL-AMT-TOTAL ≤ 0 の場合：
            WS-ACTUAL-TAX ← 0

        【過不足額の計算（参考値）】
        WS-OVER-UNDER-TAX ← WS-WITHHOLDING-TAX - WS-ACTUAL-TAX

        【税務計算結果ファイルへの書出し】
        TAXREAL ファイルへ以下の内容で1件書き出す
            TAXREAL-PROC-DATE       ← WS-PROC-DATE（処理日付）
            TAXREAL-CUST-CODE       ← SELLWRK-CUST-CODE（顧客コード）
            TAXREAL-SELL-CNT        ← SELLWRK-SELL-CNT（売付約定件数）
            TAXREAL-SELL-AMT        ← WS-SELL-AMT-TOTAL（売付金額合計）
            TAXREAL-PL-AMT          ← WS-PL-AMT-TOTAL（実現損益合計）
            TAXREAL-WITHHOLDING-TAX ← WS-WITHHOLDING-TAX（源泉徴収税額）
            TAXREAL-ACTUAL-TAX      ← WS-ACTUAL-TAX（実際の譲渡益税額：参考値）
            TAXREAL-OVER-UNDER-TAX  ← WS-OVER-UNDER-TAX（過不足額：参考値）
            TAXREAL-ACCT-TYPE       ← '2'（源泉徴収選択口座）
            → 書出しエラーの場合：E018 税務計算結果書出しエラー → RC=12 処理中断

        WS-CNT-TAX-OUT を +1 する
        WS-CNT-CUST-IN を +1 する
        WS-AMT-SELL-TOTAL  ← WS-AMT-SELL-TOTAL  + WS-SELL-AMT-TOTAL
        WS-AMT-WITH-TOTAL  ← WS-AMT-WITH-TOTAL  + WS-WITHHOLDING-TAX
        WS-AMT-ACTUAL-TOTAL ← WS-AMT-ACTUAL-TOTAL + WS-ACTUAL-TAX

        SELLWRK の次レコードを読み込む
```

---

### 5.6 ステップ6：年次源泉徴収累計ファイルの更新

#### 5.6.1 処理

```
TAXREAL ファイルを先頭から全件読み込む（再読込）

読込ループ：
    TAXREAL レコードを1件読み込む
    → EOF の場合：ループ終了
    → 読込エラーの場合：E019 → RC=12 処理中断

    【年次累計ファイルの更新（VSAM KSDS ランダムアクセス）】
    WITHCUMY ファイルをキー（TAXREAL-CUST-CODE）で READ する
    → 正常読込の場合：既存レコードを更新する（REWRITE）
        WITHCUMY-YEAR-SELL-AMT   ← WITHCUMY-YEAR-SELL-AMT   + TAXREAL-SELL-AMT
        WITHCUMY-YEAR-WITH-TAX   ← WITHCUMY-YEAR-WITH-TAX   + TAXREAL-WITHHOLDING-TAX
        WITHCUMY-YEAR-ACTUAL-TAX ← WITHCUMY-YEAR-ACTUAL-TAX + TAXREAL-ACTUAL-TAX
        WITHCUMY-LAST-UPD-DATE   ← WS-PROC-DATE
        WITHCUMY ファイルを REWRITE する
        → REWRITE エラーの場合：E020 → RC=12 処理中断

    → NOT FOUND の場合：新規レコードを追加する（WRITE）
        WITHCUMY-CUST-CODE       ← TAXREAL-CUST-CODE
        WITHCUMY-YEAR-SELL-AMT   ← TAXREAL-SELL-AMT
        WITHCUMY-YEAR-WITH-TAX   ← TAXREAL-WITHHOLDING-TAX
        WITHCUMY-YEAR-ACTUAL-TAX ← TAXREAL-ACTUAL-TAX
        WITHCUMY-FIRST-DATE      ← WS-PROC-DATE
        WITHCUMY-LAST-UPD-DATE   ← WS-PROC-DATE
        WITHCUMY ファイルを WRITE する
        → WRITE エラーの場合：E021 → RC=12 処理中断

    → その他 VSAM エラーの場合：E022 → RC=12 処理中断

【年度末処理（WS-YEAR-END = '1' の場合のみ）】
WS-YEAR-END = '1' の場合：

    (a) 年次確定アーカイブファイルの作成
        WITHCUMY ファイルを全件読み込み、GDG アーカイブへコピーする
        アーカイブ：PROD.SEC.BAT.ARCH.WITHCUMY.G
        → コピーエラーの場合：E023 → RC=12 処理中断

    (b) DB2 テーブル T_WITHHOLDING_YEAR への登録
        WITHCUMY ファイルを全件読み込み、T_WITHHOLDING_YEAR へ INSERT する
        INSERT INTO T_WITHHOLDING_YEAR (
            PROC_YEAR, CUST_CODE,
            YEAR_SELL_AMT, YEAR_WITHHOLDING, YEAR_ACTUAL_TAX, CREATE_DATE
        ) VALUES (
            :WS-PROC-YEAR, :WITHCUMY-CUST-CODE,
            :WITHCUMY-YEAR-SELL-AMT, :WITHCUMY-YEAR-WITH-TAX,
            :WITHCUMY-YEAR-ACTUAL-TAX, :WS-PROC-DATE
        )
        → DB2 エラーの場合：E301 → RC=12 処理中断

    (c) 年次累計ファイルのゼロクリア
        WITHCUMY ファイルの全レコードを読み込み、累計フィールドをゼロクリアして REWRITE する
            WITHCUMY-YEAR-SELL-AMT   ← 0
            WITHCUMY-YEAR-WITH-TAX   ← 0
            WITHCUMY-YEAR-ACTUAL-TAX ← 0
            WITHCUMY-FIRST-DATE      ← SPACES
            WITHCUMY-LAST-UPD-DATE   ← WS-PROC-DATE
        → REWRITE エラーの場合：E024 → RC=12 処理中断

    (d) 年次確定完了ログの出力
        「年次源泉徴収確定処理完了 処理年度：YYYY 確定件数：NNNNNN件」
```

---

### 5.7 ステップ7：処理結果集計・ログ出力

#### 5.7.1 処理

```
NBAT040L ファイルへ以下の内容を出力する

    ─────────────────────────────────────────────────────
    NBAT040 税務計算処理 処理結果ログ
    処理日付：YYYYMMDD
    処理開始時刻：HH:MM:SS
    処理終了時刻：HH:MM:SS
    ─────────────────────────────────────────────────────
    【処理件数】
    処理対象顧客数（源泉徴収選択口座）：NNNNNN 件
    税務計算結果出力件数              ：NNNNNN 件
    ─────────────────────────────────────────────────────
    【金額集計】
    売付金額合計                      ：NNNNNNNNNNNN 円
    源泉徴収税額合計                  ：NNNNNNNNNNNN 円
    実際の譲渡益税額合計（参考値）    ：NNNNNNNNNNNN 円
    ─────────────────────────────────────────────────────
    【年度末処理】
    年次確定処理                      ：実行 / 未実行
    ─────────────────────────────────────────────────────
    【エラー】
    エラー件数                        ：NNNNNN 件
    ─────────────────────────────────────────────────────
    処理結果                          ：正常終了 / エラー終了
    復帰コード                        ：RC=N
    ─────────────────────────────────────────────────────

WTO メッセージをオペレータコンソールへ出力する
    正常終了（RC=0）：SECB040I NBAT040 NORMAL END. DATE=YYYYMMDD RC=0000
    エラー終了（RC=8）：SECB040E NBAT040 ERROR END. DATE=YYYYMMDD RC=0008 ERR=NNNNNN
    異常終了（RC=12）：SECB040A NBAT040 ABEND. DATE=YYYYMMDD RC=0012 ERR=NNNNNN

復帰コードの設定
    WS-CNT-ERR = 0 の場合：RETURN-CODE ← 0
    WS-CNT-ERR > 0 かつ ≤ 100 の場合：RETURN-CODE ← 8
    WS-CNT-ERR > 100 の場合：RETURN-CODE ← 12
```

---

## 第6章 エラー処理

### 6.1 エラーコード一覧

#### 6.1.1 ファイルエラー（E001〜E099）

| エラーコード | エラー名称 | 発生条件 | 処理方式 | 復帰コード |
|-----------|---------|---------|---------|---------|
| E001 | パラメータエラー | パラメータファイルの形式不正・値域不正 | 致命的エラー | RC=12 |
| E002 | 非営業日エラー | 処理日付が営業日マスタに存在しない | 致命的エラー | RC=12 |
| E003 | ファイルオープンエラー（PLREAL） | 実現損益結果ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E004 | ファイルオープンエラー（COMREAL） | 手数料計算結果ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E005 | ファイルオープンエラー（CUSTMST） | 顧客マスタファイルのオープン失敗 | 致命的エラー | RC=12 |
| E006 | ファイルオープンエラー（WITHCUMY） | 年次累計ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E007 | ファイルオープンエラー（TAXREAL） | 税務計算結果ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E008 | ファイルオープンエラー（TAXERR） | エラーファイルのオープン失敗 | 致命的エラー | RC=12 |
| E009 | ファイルオープンエラー（その他） | ログ・ワークファイルのオープン失敗 | 致命的エラー | RC=12 |
| E010 | 顧客マスタ読込エラー | 顧客マスタファイルの読込失敗 | 致命的エラー | RC=12 |
| E011 | 顧客マスタ件数超過エラー | 源泉徴収選択口座が50万件を超過 | 致命的エラー | RC=12 |
| E012 | 手数料計算結果読込エラー | 手数料計算結果ファイルの読込失敗 | 致命的エラー | RC=12 |
| E013 | 売付集計書出しエラー | 売付約定金額集計ワークへの書出し失敗 | 致命的エラー | RC=12 |
| E014 | ソートエラー（売付集計） | 売付集計ワークのソート失敗 | 致命的エラー | RC=12 |
| E015 | 実現損益結果読込エラー | 実現損益計算結果ファイルの読込失敗 | 致命的エラー | RC=12 |
| E016 | 損益集計書出しエラー | 実現損益集計ワークへの書出し失敗 | 致命的エラー | RC=12 |
| E017 | ソートエラー（損益集計） | 損益集計ワークのソート失敗 | 致命的エラー | RC=12 |
| E018 | 税務計算結果書出しエラー | 税務計算結果ファイルへの書出し失敗 | 致命的エラー | RC=12 |
| E019 | 税務計算結果読込エラー（累計更新） | 累計更新処理中の読込失敗 | 致命的エラー | RC=12 |
| E020 | 年次累計 REWRITE エラー | 年次累計ファイルの REWRITE 失敗 | 致命的エラー | RC=12 |
| E021 | 年次累計 WRITE エラー | 年次累計ファイルへの新規 WRITE 失敗 | 致命的エラー | RC=12 |
| E022 | 年次累計 VSAM エラー | 年次累計ファイルのその他 VSAM エラー | 致命的エラー | RC=12 |
| E023 | 年次アーカイブ作成エラー | 年次確定アーカイブファイルの作成失敗 | 致命的エラー | RC=12 |
| E024 | 年次累計クリアエラー | 年次累計ファイルのゼロクリア失敗 | 致命的エラー | RC=12 |

#### 6.1.2 DB2 エラー（E300〜E399）

| エラーコード | エラー名称 | 発生条件 | 処理方式 | 復帰コード |
|-----------|---------|---------|---------|---------|
| E301 | DB2 INSERT エラー（年次確定） | T_WITHHOLDING_YEAR への INSERT 失敗 | 致命的エラー | RC=12 |

---

## 第7章 実行条件

### 7.1 前提条件

| 条件 | 内容 |
|-----|-----|
| 先行ジョブ完了 | NBAT020（損益計算処理）が RC≤4 で正常終了していること |
| 先行ジョブ完了 | NBAT030（手数料計算処理）が RC≤4 で正常終了していること |
| 実現損益結果ファイル存在 | PLREAL ファイルが存在していること |
| 手数料計算結果ファイル存在 | COMREAL ファイルが存在していること |
| 顧客マスタファイル存在 | CUSTMST ファイルが存在し、最新の顧客情報が格納されていること |
| 年次累計ファイル存在 | WITHCUMY ファイルが存在していること |

### 7.2 実行スケジュール

| 項目 | 内容 |
|-----|------|
| 実行頻度 | 毎営業日（NBAT020・NBAT030 の両方完了後） |
| 標準処理時間 | 約20分（通常日） |
| 年度末処理時間 | 約35分（3月末日：年次確定処理が追加） |
| タイムアウト時間 | 60分 |

### 7.3 後続ジョブへの影響

| 後続ジョブ | ジョブID | 起動条件 | 本処理の影響 |
|---------|---------|---------|-----------|
| 帳票出力処理 | NBAT050 | NBAT040 が RC≤4 で完了後 | 税務計算結果ファイル（TAXREAL）が入力となる |
| 翌日準備処理 | NBAT099 | NBAT050 が RC≤4 で完了後 | 源泉徴収税額を顧客の現金残高から控除する |

### 7.4 リラン手順

```
(1) エラー原因の特定
    → NBAT040L（処理結果ログファイル）を確認する

(2) 出力ファイルのクリア
    TAXREAL  → 空ファイルに初期化
    TAXERR   → 空ファイルに初期化
    NBAT040L → 空ファイルに初期化

(3) 更新ファイルの復旧
    WITHCUMY（年次累計ファイル）が中途半端に更新されている場合：
        → 前日の WITHCUMY バックアップから復旧する
        → 復旧後、当日分の源泉徴収税額を再計算して加算する

(4) NBAT040 の再実行
    同一パラメータ（処理日付）で NBAT040 を再実行する

(5) 再実行後の確認
    → NBAT040L で正常終了を確認する
    → TAXREAL の件数が前回実行時と一致することを確認する
    → WITHCUMY の更新内容が正しいことを確認する
```

---

## 第8章 関連ドキュメント一覧

| ドキュメントID | ドキュメント名 | 版数 | 関連種別 |
|-------------|-------------|-----|---------|
| SEC-BAT-RD-001 | 夜間バッチ処理 業務要件定義書 | v1.0 | 上位ドキュメント |
| SEC-BAT-SR-001 | 夜間バッチ処理 システム化要件定義書 | v1.0 | 上位ドキュメント |
| SEC-BAT-SD-001 | システム方式設計書 | v1.0 | 上位ドキュメント |
| SEC-BAT-FD-002 | 損益計算処理 機能設計書 | v1.0 | 先行処理 |
| SEC-BAT-FD-003 | 手数料計算処理 機能設計書 | v1.0 | 先行処理 |
| SEC-BAT-FD-004 | 税務計算処理 機能設計書（第1分冊） | v1.0 | 同一機能 |
| SEC-BAT-FD-005 | 帳票出力処理 機能設計書 | v1.0 | 後続処理 |
| SEC-BAT-LD-003 | 損益計算結果ファイル ファイル設計書 | v1.0 | 入力ファイル |
| SEC-BAT-LD-004 | 手数料計算結果ファイル ファイル設計書 | v1.0 | 入力ファイル |
| SEC-BAT-LD-025 | 税務計算結果ファイル ファイル設計書 | v1.0 | 出力ファイル |
| SEC-BAT-JD-001 | 夜間バッチ ジョブ設計書 | v1.0 | JCL・異常終了対応 |

---

*以上（第2分冊）*