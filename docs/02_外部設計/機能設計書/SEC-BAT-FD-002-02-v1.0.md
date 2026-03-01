# 損益計算処理 機能設計書（第2分冊：処理詳細 実現損益計算 ステップ1〜ステップ5）

| 項目 | 内容 |
|-----|------|
| ドキュメントID | SEC-BAT-FD-002-02 |
| ドキュメント名 | 損益計算処理 機能設計書（第2分冊） |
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

## 第4章 処理詳細（実現損益計算：ステップ1〜ステップ5）

### 4.1 ステップ1：初期処理

#### 4.1.1 処理概要

| 項目 | 内容 |
|-----|------|
| 処理名 | 初期処理 |
| プログラムID | SECB020 |
| 処理区分 | 初期処理 |
| 処理方式 | 順次処理 |

#### 4.1.2 入力

| 項目 | 内容 |
|-----|------|
| 入力ファイル | NBATPRM（夜間バッチパラメータファイル） |
| 入力内容 | 処理日付（YYYYMMDD）、月末フラグ（0/1）、年度末フラグ（0/1）、テストモードフラグ（0/1） |

#### 4.1.3 処理

**(1) パラメータファイル読込**

```
NBATPRM ファイルをオープンする
先頭レコードを1件読み込む
パラメータレコードの内容を作業領域に格納する
    WS-PROC-DATE    ← パラメータ処理日付
    WS-MONTH-END    ← 月末フラグ
    WS-YEAR-END     ← 年度末フラグ
    WS-TEST-MODE    ← テストモードフラグ
NBATPRM ファイルをクローズする
```

**(2) 処理日付確認**

```
WS-PROC-DATE の形式チェックを行う（YYYYMMDD 形式であること）
    → 形式不正の場合：E001 パラメータエラー → RC=12 処理中断

WS-PROC-DATE の値域チェックを行う
    月（MM）：01〜12 の範囲内であること
    日（DD）：01〜31 の範囲内であること（月ごとの最大日数チェックを含む）
    → 値域不正の場合：E001 パラメータエラー → RC=12 処理中断

WS-PROC-DATE が営業日であることを確認する
    DB2 テーブル T_BIZDAY（営業日マスタ）を参照する
    SELECT COUNT(*) FROM T_BIZDAY
        WHERE BIZDAY_DATE = :WS-PROC-DATE
          AND BIZDAY_FLG  = '1'
    → 件数 = 0 の場合：E002 非営業日エラー → RC=12 処理中断
    → DB2 エラーの場合：E301 DB2 アクセスエラー → RC=12 処理中断
```

**(3) 各ファイルオープン**

```
以下のファイルを順次オープンする
    YAKJIN  （INPUT）  → オープン失敗時：E003 ファイルオープンエラー → RC=12 処理中断
    CUSTBAL （INPUT）  → オープン失敗時：E004 ファイルオープンエラー → RC=12 処理中断
    STKMST  （INPUT）  → オープン失敗時：E005 ファイルオープンエラー → RC=12 処理中断
    JIKAMST （INPUT）  → オープン失敗時：E006 ファイルオープンエラー → RC=12 処理中断
    PLCUM   （I-O）    → オープン失敗時：E007 ファイルオープンエラー → RC=12 処理中断
    PLCUMY  （I-O）    → オープン失敗時：E008 ファイルオープンエラー → RC=12 処理中断
    PLREAL  （OUTPUT） → オープン失敗時：E009 ファイルオープンエラー → RC=12 処理中断
    PLEVAL  （OUTPUT） → オープン失敗時：E010 ファイルオープンエラー → RC=12 処理中断
    PLERR   （OUTPUT） → オープン失敗時：E011 ファイルオープンエラー → RC=12 処理中断
    PLWARN  （OUTPUT） → オープン失敗時：E012 ファイルオープンエラー → RC=12 処理中断
    NBAT020L（OUTPUT） → オープン失敗時：E013 ファイルオープンエラー → RC=12 処理中断
    YAKSWRK （OUTPUT） → オープン失敗時：E014 ファイルオープンエラー → RC=12 処理中断
```

**(4) カウンタ初期化**

```
以下の処理カウンタをゼロに初期化する
    WS-CNT-YAKJ-IN      ← 約定ファイル読込件数
    WS-CNT-YAKJ-SELL    ← 売付約定抽出件数
    WS-CNT-PLREAL-OUT   ← 実現損益計算結果出力件数
    WS-CNT-PLEVAL-OUT   ← 評価損益計算結果出力件数
    WS-CNT-CUSTBAL-IN   ← 残高ファイル読込件数
    WS-CNT-CUSTBAL-UPD  ← 残高ファイル更新件数
    WS-CNT-ERR          ← エラー件数
    WS-CNT-WARN         ← 警告件数
    WS-AMT-PLREAL-GAIN  ← 実現益合計金額
    WS-AMT-PLREAL-LOSS  ← 実現損合計金額
    WS-AMT-PLEVAL-GAIN  ← 評価益合計金額
    WS-AMT-PLEVAL-LOSS  ← 評価損合計金額
```

#### 4.1.4 出力

| 項目 | 内容 |
|-----|------|
| 作業領域 | 処理日付・各フラグ・カウンタ（初期化済み） |
| 状態 | 全入出力ファイルオープン済み |

#### 4.1.5 条件

| 条件 | 処理 |
|-----|-----|
| パラメータファイル読込エラー | E001 → RC=12 処理中断 |
| 処理日付形式不正 | E001 → RC=12 処理中断 |
| 処理日付が非営業日 | E002 → RC=12 処理中断 |
| ファイルオープンエラー | E003〜E014 → RC=12 処理中断 |

---

### 4.2 ステップ2：マスタデータ読込

#### 4.2.1 処理概要

| 項目 | 内容 |
|-----|------|
| 処理名 | マスタデータ読込 |
| プログラムID | SECB020 |
| 処理区分 | 初期処理 |
| 処理方式 | 全件読込・メモリテーブル展開 |

#### 4.2.2 入力

| 項目 | 内容 |
|-----|------|
| 入力ファイル | STKMST（銘柄マスタファイル） |
| 入力ファイル | JIKAMST（時価データファイル） |

#### 4.2.3 処理

**(1) 銘柄マスタテーブル展開**

```
WS-STK-TBL-CNT ← 0 に初期化する
STKMST ファイルを先頭から全件読み込む
    読込ループ：
        STKMST レコードを1件読み込む
        → EOF の場合：ループ終了
        → 読込エラーの場合：E015 銘柄マスタ読込エラー → RC=12 処理中断

        WS-STK-TBL-CNT を +1 する
        WS-STK-TBL-CNT が 5,000 を超えた場合：
            → E016 銘柄マスタ件数超過エラー → RC=12 処理中断

        WS-STK-TBL（WS-STK-TBL-CNT）に以下を格納する
            WS-STK-CODE（I）  ← STKMST-STK-CODE（銘柄コード）
            WS-STK-NAME（I）  ← STKMST-STK-NAME（銘柄名）
            WS-STK-MARKET（I）← STKMST-MARKET-CD（市場区分コード）
            WS-STK-UNIT（I）  ← STKMST-TRADE-UNIT（売買単位）
            WS-STK-STATUS（I）← STKMST-STATUS（銘柄状態）

    ループ終了後：
        WS-STK-TBL-CNT 件の銘柄マスタをメモリテーブルに展開完了
        処理ログに銘柄マスタ展開件数を出力する
```

**(2) 時価テーブル展開**

```
WS-JIKA-TBL-CNT ← 0 に初期化する
JIKAMST ファイルを先頭から全件読み込む
    読込ループ：
        JIKAMST レコードを1件読み込む
        → EOF の場合：ループ終了
        → 読込エラーの場合：E017 時価データ読込エラー → RC=12 処理中断

        WS-JIKA-TBL-CNT を +1 する
        WS-JIKA-TBL-CNT が 5,000 を超えた場合：
            → E018 時価データ件数超過エラー → RC=12 処理中断

        WS-JIKA-TBL（WS-JIKA-TBL-CNT）に以下を格納する
            WS-JIKA-STK-CODE（I）  ← JIKAMST-STK-CODE（銘柄コード）
            WS-JIKA-TODAY（I）     ← JIKAMST-TODAY-PRICE（当日終値）
            WS-JIKA-YESTERDAY（I） ← JIKAMST-YEST-PRICE（前日終値）
            WS-JIKA-STATUS（I）    ← JIKAMST-PRICE-STATUS（時価状態）
                                      '0'：通常  '1'：ストップ高  '2'：ストップ安
                                      '3'：売買停止  '9'：時価未取得

    ループ終了後：
        WS-JIKA-TBL-CNT 件の時価データをメモリテーブルに展開完了
        処理ログに時価テーブル展開件数を出力する
```

#### 4.2.4 出力

| 項目 | 内容 |
|-----|------|
| メモリテーブル | 銘柄マスタテーブル（WS-STK-TBL）：最大5,000件 |
| メモリテーブル | 時価テーブル（WS-JIKA-TBL）：最大5,000件 |

#### 4.2.5 条件

| 条件 | 処理 |
|-----|-----|
| 銘柄マスタ読込エラー | E015 → RC=12 処理中断 |
| 銘柄マスタ件数超過（5,000件超） | E016 → RC=12 処理中断 |
| 時価データ読込エラー | E017 → RC=12 処理中断 |
| 時価データ件数超過（5,000件超） | E018 → RC=12 処理中断 |

---

### 4.3 ステップ3：売付約定データ抽出・集計

#### 4.3.1 処理概要

| 項目 | 内容 |
|-----|------|
| 処理名 | 売付約定データ抽出・集計 |
| プログラムID | SECB020 |
| 処理区分 | 前処理 |
| 処理方式 | 順次読込・ソート・集計 |

#### 4.3.2 入力

| 項目 | 内容 |
|-----|------|
| 入力ファイル | YAKJIN（約定ファイル：当日受渡分） |

#### 4.3.3 処理

**(1) 売付約定の抽出**

```
YAKJIN ファイルを先頭から全件読み込む
    読込ループ：
        YAKJIN レコードを1件読み込む
        → EOF の場合：ループ終了
        → 読込エラーの場合：E019 約定ファイル読込エラー → RC=12 処理中断

        WS-CNT-YAKJ-IN を +1 する

        以下の条件をすべて満たすレコードを売付約定として抽出する
            条件1：YAKJIN-BAIBAI-KBN（売買区分）= '2'（売付）
            条件2：YAKJIN-UKEWATASHI-DATE（受渡日）= WS-PROC-DATE（処理日付）
            条件3：YAKJIN-STATUS（約定状態）= '1'（確定）

        条件を満たす場合：
            YAKSWRK ファイルへ以下の内容で1件書き出す
                YAKSWRK-CUST-CODE  ← YAKJIN-CUST-CODE（顧客コード）
                YAKSWRK-STK-CODE   ← YAKJIN-STK-CODE（銘柄コード）
                YAKSWRK-YAKJ-DATE  ← YAKJIN-YAKJ-DATE（約定日）
                YAKSWRK-YAKJ-PRICE ← YAKJIN-YAKJ-PRICE（約定単価）
                YAKSWRK-YAKJ-QTY   ← YAKJIN-YAKJ-QTY（約定数量）
                YAKSWRK-YAKJ-AMT   ← YAKJIN-YAKJ-AMT（約定金額）
            WS-CNT-YAKJ-SELL を +1 する

    ループ終了後：
        YAKSWRK ファイルをクローズする
        処理ログに売付約定抽出件数を出力する
```

**(2) 売付約定のソート**

```
YAKSWRK ファイルを以下のキーでソートする
    第1キー：YAKSWRK-CUST-CODE（顧客コード）昇順
    第2キー：YAKSWRK-STK-CODE（銘柄コード）昇順
    第3キー：YAKSWRK-YAKJ-DATE（約定日）昇順

ソート結果を YAKSWK2 ファイルへ出力する
    → ソートエラーの場合：E020 ソートエラー → RC=12 処理中断
```

**(3) 売付約定の集計**

```
YAKSWK2 ファイルを先頭から全件読み込む
    前回の顧客コード・銘柄コードを保持する作業領域を初期化する
        WS-PREV-CUST-CODE ← SPACES
        WS-PREV-STK-CODE  ← SPACES

    集計作業領域を初期化する
        WS-AGG-SELL-QTY   ← 0（集計売付数量）
        WS-AGG-SELL-AMT   ← 0（集計売付金額）
        WS-AGG-SELL-CNT   ← 0（集計約定件数）

    読込ループ：
        YAKSWK2 レコードを1件読み込む
        → EOF の場合：
            最終グループの集計結果を YAKSWK2 集計ワークへ書き出す（後述）
            ループ終了
        → 読込エラーの場合：E021 集計ワーク読込エラー → RC=12 処理中断

        【グループブレーク判定】
        YAKSWK2-CUST-CODE ≠ WS-PREV-CUST-CODE
        または YAKSWK2-STK-CODE ≠ WS-PREV-STK-CODE の場合：
            （初回読込時を除く）
            集計結果を YAKSWK2 集計ワークへ書き出す
                YAKSWK2-AGG-CUST-CODE  ← WS-PREV-CUST-CODE
                YAKSWK2-AGG-STK-CODE   ← WS-PREV-STK-CODE
                YAKSWK2-AGG-SELL-QTY   ← WS-AGG-SELL-QTY
                YAKSWK2-AGG-SELL-AMT   ← WS-AGG-SELL-AMT
                YAKSWK2-AGG-SELL-CNT   ← WS-AGG-SELL-CNT
                YAKSWK2-AGG-AVG-PRICE  ← WS-AGG-SELL-AMT ÷ WS-AGG-SELL-QTY
                    ※ 小数点以下は切り捨て（円未満切り捨て）
            集計作業領域をゼロクリアする

        集計作業領域を更新する
            WS-AGG-SELL-QTY ← WS-AGG-SELL-QTY + YAKSWK2-YAKJ-QTY
            WS-AGG-SELL-AMT ← WS-AGG-SELL-AMT + YAKSWK2-YAKJ-AMT
            WS-AGG-SELL-CNT ← WS-AGG-SELL-CNT + 1

        前回キーを更新する
            WS-PREV-CUST-CODE ← YAKSWK2-CUST-CODE
            WS-PREV-STK-CODE  ← YAKSWK2-STK-CODE

    ループ終了後：
        処理ログに売付約定集計件数（顧客・銘柄単位）を出力する
```

#### 4.3.4 出力

| 項目 | 内容 |
|-----|------|
| 出力ファイル | YAKSWK2（売付約定集計ワークファイル：顧客・銘柄単位に集計済み） |

#### 4.3.5 条件

| 条件 | 処理 |
|-----|-----|
| 約定ファイル読込エラー | E019 → RC=12 処理中断 |
| ソートエラー | E020 → RC=12 処理中断 |
| 集計ワーク読込エラー | E021 → RC=12 処理中断 |
| 売付約定が0件 | 警告ログを出力し、ステップ4をスキップしてステップ6へ進む |

---

### 4.4 ステップ4：実現損益計算

#### 4.4.1 処理概要

| 項目 | 内容 |
|-----|------|
| 処理名 | 実現損益計算 |
| プログラムID | SECB020 |
| 処理区分 | 主処理 |
| 処理方式 | マッチング処理（2ファイル同時読込） |

#### 4.4.2 入力

| 項目 | 内容 |
|-----|------|
| 入力ファイル | YAKSWK2（売付約定集計ワークファイル：顧客コード・銘柄コード順） |
| 入力ファイル | CUSTBAL（顧客有価証券残高ファイル：顧客コード・銘柄コード順） |

#### 4.4.3 処理

**(1) マッチング処理の初期化**

```
YAKSWK2 ファイルをオープンする（INPUT）
CUSTBAL ファイルをオープンする（INPUT）

YAKSWK2 の先頭レコードを1件読み込む（WS-YAKSWK2-REC に格納）
    → EOF の場合：WS-YAKSWK2-EOF ← '1'
    → 読込エラーの場合：E022 → RC=12 処理中断

CUSTBAL の先頭レコードを1件読み込む（WS-CUSTBAL-REC に格納）
    → EOF の場合：WS-CUSTBAL-EOF ← '1'
    → 読込エラーの場合：E023 → RC=12 処理中断
```

**(2) マッチング処理ループ**

```
【マッチングループ】
WS-YAKSWK2-EOF = '1' かつ WS-CUSTBAL-EOF = '1' の場合：ループ終了

【ケース判定】

ケース1：WS-YAKSWK2-EOF = '0' かつ WS-CUSTBAL-EOF = '1'
    または WS-YAKSWK2-EOF = '0' かつ
    （YAKSWK2-AGG-CUST-CODE < CUSTBAL-CUST-CODE
     または（YAKSWK2-AGG-CUST-CODE = CUSTBAL-CUST-CODE
             かつ YAKSWK2-AGG-STK-CODE < CUSTBAL-STK-CODE））の場合：
    → 売付約定集計ワークのみ存在（残高なし）
    → E203 残高なし売付エラー → エラーファイルへ書出し・処理継続
    → YAKSWK2 の次レコードを読み込む

ケース2：WS-CUSTBAL-EOF = '0' かつ WS-YAKSWK2-EOF = '1'
    または WS-CUSTBAL-EOF = '0' かつ
    （CUSTBAL-CUST-CODE < YAKSWK2-AGG-CUST-CODE
     または（CUSTBAL-CUST-CODE = YAKSWK2-AGG-CUST-CODE
             かつ CUSTBAL-STK-CODE < YAKSWK2-AGG-STK-CODE））の場合：
    → 残高ファイルのみ存在（当日売付なし）
    → 実現損益計算は不要（スキップ）
    → CUSTBAL の次レコードを読み込む

ケース3：YAKSWK2-AGG-CUST-CODE = CUSTBAL-CUST-CODE
    かつ YAKSWK2-AGG-STK-CODE = CUSTBAL-STK-CODE の場合：
    → 両ファイルにキー一致レコードが存在（売付あり）
    → 実現損益計算を実行する（後述）
    → YAKSWK2 の次レコードを読み込む
    → CUSTBAL の次レコードを読み込む
```

**(3) 実現損益計算（ケース3の詳細）**

```
【取得単価の確認】
CUSTBAL-TAKE-PRICE（取得単価）= 0 の場合：
    → E201 取得単価ゼロエラー → エラーファイルへ書出し・処理継続
    → WS-CNT-ERR を +1 する
    → 次のマッチングループへ

【実現損益の計算】
WS-SELL-AVG-PRICE ← YAKSWK2-AGG-AVG-PRICE（売付加重平均単価）
WS-TAKE-PRICE     ← CUSTBAL-TAKE-PRICE（取得単価：総平均法）
WS-SELL-QTY       ← YAKSWK2-AGG-SELL-QTY（売付数量合計）

WS-PLREAL-AMT ← （WS-SELL-AVG-PRICE - WS-TAKE-PRICE）× WS-SELL-QTY
    ※ 計算は COMP-3（パック10進数）で行う
    ※ 中間計算の桁あふれに注意すること（最大桁数：単価9桁×数量7桁＝16桁）
    ※ 円未満の端数は切り捨てとする

【損益区分の判定】
WS-PLREAL-AMT > 0 の場合：WS-PLREAL-KBN ← '1'（売却益）
WS-PLREAL-AMT = 0 の場合：WS-PLREAL-KBN ← '0'（損益ゼロ）
WS-PLREAL-AMT < 0 の場合：WS-PLREAL-KBN ← '2'（売却損）

【実現損益計算結果ファイルへの書出し】
PLREAL ファイルへ以下の内容で1件書き出す
    PLREAL-PROC-DATE    ← WS-PROC-DATE（処理日付）
    PLREAL-CUST-CODE    ← CUSTBAL-CUST-CODE（顧客コード）
    PLREAL-STK-CODE     ← CUSTBAL-STK-CODE（銘柄コード）
    PLREAL-SELL-QTY     ← WS-SELL-QTY（売付数量）
    PLREAL-SELL-AMT     ← YAKSWK2-AGG-SELL-AMT（売付金額合計）
    PLREAL-SELL-PRICE   ← WS-SELL-AVG-PRICE（売付加重平均単価）
    PLREAL-TAKE-PRICE   ← WS-TAKE-PRICE（取得単価）
    PLREAL-TAKE-AMT     ← WS-TAKE-PRICE × WS-SELL-QTY（取得金額）
    PLREAL-PL-AMT       ← WS-PLREAL-AMT（実現損益金額）
    PLREAL-PL-KBN       ← WS-PLREAL-KBN（損益区分）
    PLREAL-YAKJ-CNT     ← YAKSWK2-AGG-SELL-CNT（約定件数）
    → 書出しエラーの場合：E024 実現損益結果書出しエラー → RC=12 処理中断

WS-CNT-PLREAL-OUT を +1 する

【合計金額の累計】
WS-PLREAL-KBN = '1'（売却益）の場合：
    WS-AMT-PLREAL-GAIN ← WS-AMT-PLREAL-GAIN + WS-PLREAL-AMT
WS-PLREAL-KBN = '2'（売却損）の場合：
    WS-AMT-PLREAL-LOSS ← WS-AMT-PLREAL-LOSS + WS-PLREAL-AMT（絶対値）
```

#### 4.4.4 出力

| 項目 | 内容 |
|-----|------|
| 出力ファイル | PLREAL（実現損益計算結果ファイル） |
| 出力ファイル | PLERR（損益計算エラーファイル：E201・E203 エラー分） |

#### 4.4.5 条件

| 条件 | 処理 |
|-----|-----|
| 取得単価 = 0 | E201 → エラーファイルへ書出し・処理継続 |
| 残高なし売付 | E203 → エラーファイルへ書出し・処理継続 |
| 実現損益結果書出しエラー | E024 → RC=12 処理中断 |

---

### 4.5 ステップ5：実現損益累計更新

#### 4.5.1 処理概要

| 項目 | 内容 |
|-----|------|
| 処理名 | 実現損益累計更新 |
| プログラムID | SECB020 |
| 処理区分 | 主処理 |
| 処理方式 | VSAM KSDS ランダムアクセス（READ/REWRITE/WRITE） |

#### 4.5.2 入力

| 項目 | 内容 |
|-----|------|
| 入力ファイル | PLREAL（実現損益計算結果ファイル：ステップ4の出力） |
| 入出力ファイル | PLCUM（月次実現損益累計ファイル） |
| 入出力ファイル | PLCUMY（年次実現損益累計ファイル） |

#### 4.5.3 処理

**(1) 月次実現損益累計ファイルの更新**

```
PLREAL ファイルを先頭から全件読み込む
    読込ループ：
        PLREAL レコードを1件読み込む
        → EOF の場合：ループ終了
        → 読込エラーの場合：E025 → RC=12 処理中断

        【月次累計ファイルの検索】
        PLCUM ファイルをキー（PLREAL-CUST-CODE + PLREAL-STK-CODE）で READ する
        → 正常読込の場合：既存レコードを更新する（REWRITE）
            PLCUM-MONTH-SELL-QTY  ← PLCUM-MONTH-SELL-QTY  + PLREAL-SELL-QTY
            PLCUM-MONTH-SELL-AMT  ← PLCUM-MONTH-SELL-AMT  + PLREAL-SELL-AMT
            PLCUM-MONTH-TAKE-AMT  ← PLCUM-MONTH-TAKE-AMT  + PLREAL-TAKE-AMT
            PLCUM-MONTH-PL-AMT    ← PLCUM-MONTH-PL-AMT    + PLREAL-PL-AMT
            PLCUM-MONTH-GAIN-AMT  ← PLCUM-MONTH-GAIN-AMT  + PLREAL-PL-AMT（益の場合のみ）
            PLCUM-MONTH-LOSS-AMT  ← PLCUM-MONTH-LOSS-AMT  + PLREAL-PL-AMT（損の場合のみ）
            PLCUM-LAST-UPD-DATE   ← WS-PROC-DATE
            PLCUM ファイルを REWRITE する
            → REWRITE エラーの場合：E026 → RC=12 処理中断

        → NOT FOUND の場合：新規レコードを追加する（WRITE）
            PLCUM-CUST-CODE       ← PLREAL-CUST-CODE
            PLCUM-STK-CODE        ← PLREAL-STK-CODE
            PLCUM-MONTH-SELL-QTY  ← PLREAL-SELL-QTY
            PLCUM-MONTH-SELL-AMT  ← PLREAL-SELL-AMT
            PLCUM-MONTH-TAKE-AMT  ← PLREAL-TAKE-AMT
            PLCUM-MONTH-PL-AMT    ← PLREAL-PL-AMT
            PLCUM-MONTH-GAIN-AMT  ← PLREAL-PL-AMT（益の場合のみ）
            PLCUM-MONTH-LOSS-AMT  ← PLREAL-PL-AMT（損の場合のみ）
            PLCUM-FIRST-DATE      ← WS-PROC-DATE
            PLCUM-LAST-UPD-DATE   ← WS-PROC-DATE
            PLCUM ファイルを WRITE する
            → WRITE エラーの場合：E027 → RC=12 処理中断

        → その他 VSAM エラーの場合：E028 → RC=12 処理中断
```

**(2) 年次実現損益累計ファイルの更新**

```
PLREAL ファイルを先頭から全件読み込む（再読込）
    ※ PLREAL ファイルを先頭に戻してから読み込む

    読込ループ：
        PLREAL レコードを1件読み込む
        → EOF の場合：ループ終了
        → 読込エラーの場合：E025 → RC=12 処理中断

        【年次累計ファイルの検索】
        PLCUMY ファイルをキー（PLREAL-CUST-CODE + PLREAL-STK-CODE）で READ する
        → 正常読込の場合：既存レコードを更新する（REWRITE）
            PLCUMY-YEAR-SELL-QTY  ← PLCUMY-YEAR-SELL-QTY  + PLREAL-SELL-QTY
            PLCUMY-YEAR-SELL-AMT  ← PLCUMY-YEAR-SELL-AMT  + PLREAL-SELL-AMT
            PLCUMY-YEAR-TAKE-AMT  ← PLCUMY-YEAR-TAKE-AMT  + PLREAL-TAKE-AMT
            PLCUMY-YEAR-PL-AMT    ← PLCUMY-YEAR-PL-AMT    + PLREAL-PL-AMT
            PLCUMY-YEAR-GAIN-AMT  ← PLCUMY-YEAR-GAIN-AMT  + PLREAL-PL-AMT（益の場合のみ）
            PLCUMY-YEAR-LOSS-AMT  ← PLCUMY-YEAR-LOSS-AMT  + PLREAL-PL-AMT（損の場合のみ）
            PLCUMY-LAST-UPD-DATE  ← WS-PROC-DATE
            PLCUMY ファイルを REWRITE する
            → REWRITE エラーの場合：E029 → RC=12 処理中断

        → NOT FOUND の場合：新規レコードを追加する（WRITE）
            PLCUMY-CUST-CODE      ← PLREAL-CUST-CODE
            PLCUMY-STK-CODE       ← PLREAL-STK-CODE
            PLCUMY-YEAR-SELL-QTY  ← PLREAL-SELL-QTY
            PLCUMY-YEAR-SELL-AMT  ← PLREAL-SELL-AMT
            PLCUMY-YEAR-TAKE-AMT  ← PLREAL-TAKE-AMT
            PLCUMY-YEAR-PL-AMT    ← PLREAL-PL-AMT
            PLCUMY-YEAR-GAIN-AMT  ← PLREAL-PL-AMT（益の場合のみ）
            PLCUMY-YEAR-LOSS-AMT  ← PLREAL-PL-AMT（損の場合のみ）
            PLCUMY-FIRST-DATE     ← WS-PROC-DATE
            PLCUMY-LAST-UPD-DATE  ← WS-PROC-DATE
            PLCUMY ファイルを WRITE する
            → WRITE エラーの場合：E030 → RC=12 処理中断

        → その他 VSAM エラーの場合：E031 → RC=12 処理中断
```

#### 4.5.4 出力

| 項目 | 内容 |
|-----|------|
| 更新ファイル | PLCUM（月次実現損益累計ファイル：当日分を加算更新） |
| 更新ファイル | PLCUMY（年次実現損益累計ファイル：当日分を加算更新） |

#### 4.5.5 条件

| 条件 | 処理 |
|-----|-----|
| PLREAL 読込エラー | E025 → RC=12 処理中断 |
| PLCUM REWRITE エラー | E026 → RC=12 処理中断 |
| PLCUM WRITE エラー | E027 → RC=12 処理中断 |
| PLCUM その他 VSAM エラー | E028 → RC=12 処理中断 |
| PLCUMY REWRITE エラー | E029 → RC=12 処理中断 |
| PLCUMY WRITE エラー | E030 → RC=12 処理中断 |
| PLCUMY その他 VSAM エラー | E031 → RC=12 処理中断 |

---

*以上（第2分冊）　第3分冊へ続く*