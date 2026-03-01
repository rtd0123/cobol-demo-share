# 損益計算処理 機能設計書（第3分冊：処理詳細 評価損益計算 ステップ6〜ステップ9）

| 項目 | 内容 |
|-----|------|
| ドキュメントID | SEC-BAT-FD-002-03 |
| ドキュメント名 | 損益計算処理 機能設計書（第3分冊） |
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

## 第5章 処理詳細（評価損益計算：ステップ6〜ステップ9）

### 5.1 ステップ6：評価損益計算

#### 5.1.1 処理概要

| 項目 | 内容 |
|-----|------|
| 処理名 | 評価損益計算 |
| プログラムID | SECB020 |
| 処理区分 | 主処理 |
| 処理方式 | 順次読込・メモリテーブル参照 |

#### 5.1.2 入力

| 項目 | 内容 |
|-----|------|
| 入力ファイル | CUSTBAL（顧客有価証券残高ファイル：全件） |
| 参照テーブル | WS-JIKA-TBL（時価テーブル：ステップ2で展開済み） |
| 参照テーブル | WS-STK-TBL（銘柄マスタテーブル：ステップ2で展開済み） |

#### 5.1.3 処理

**(1) 評価損益計算ループの初期化**

```
CUSTBAL ファイルを先頭に戻す（CLOSE → OPEN INPUT）
    → オープンエラーの場合：E032 → RC=12 処理中断

WS-CUSTBAL-EOF ← '0' に初期化する
```

**(2) 評価損益計算ループ**

```
【評価損益計算ループ】
CUSTBAL ファイルを先頭から全件読み込む

    読込ループ：
        CUSTBAL レコードを1件読み込む
        → EOF の場合：ループ終了
        → 読込エラーの場合：E033 残高ファイル読込エラー → RC=12 処理中断

        WS-CNT-CUSTBAL-IN を +1 する

        【保有数量チェック】
        CUSTBAL-HOLD-QTY（保有数量）= 0 の場合：
            → 評価損益計算は不要（スキップ）
            → 次レコードへ

        【銘柄マスタテーブルの検索】
        WS-STK-TBL から CUSTBAL-STK-CODE に一致するレコードを検索する
            → 見つからない場合：E204 銘柄マスタ未登録警告 → 警告ファイルへ書出し・処理継続
                WS-STK-NAME   ← SPACES（銘柄名は空白）
                WS-STK-MARKET ← '9'（市場区分不明）
            → 見つかった場合：
                WS-STK-NAME   ← WS-STK-TBL（I）-STK-NAME
                WS-STK-MARKET ← WS-STK-TBL（I）-STK-MARKET

        【時価テーブルの検索】
        WS-JIKA-TBL から CUSTBAL-STK-CODE に一致するレコードを検索する
            → 見つかった場合：
                WS-JIKA-STATUS ← WS-JIKA-TBL（I）-JIKA-STATUS
                WS-TODAY-PRICE ← WS-JIKA-TBL（I）-JIKA-TODAY
                WS-YEST-PRICE  ← WS-JIKA-TBL（I）-JIKA-YESTERDAY

            → 見つからない場合：
                WS-JIKA-STATUS ← '9'（時価未取得）
                WS-TODAY-PRICE ← 0
                WS-YEST-PRICE  ← 0

        【評価単価の決定】
        WS-JIKA-STATUS = '0'（通常）の場合：
            WS-EVAL-PRICE ← WS-TODAY-PRICE（当日終値を使用）

        WS-JIKA-STATUS = '1'（ストップ高）の場合：
            WS-EVAL-PRICE ← WS-TODAY-PRICE（ストップ高値を使用）
            E202 時価未取得警告（ストップ高）→ 警告ファイルへ書出し・処理継続

        WS-JIKA-STATUS = '2'（ストップ安）の場合：
            WS-EVAL-PRICE ← WS-TODAY-PRICE（ストップ安値を使用）
            E202 時価未取得警告（ストップ安）→ 警告ファイルへ書出し・処理継続

        WS-JIKA-STATUS = '3'（売買停止）の場合：
            WS-EVAL-PRICE ← CUSTBAL-EVAL-PRICE（前日評価単価を使用）
            E202 時価未取得警告（売買停止）→ 警告ファイルへ書出し・処理継続
            WS-CNT-WARN を +1 する

        WS-JIKA-STATUS = '9'（時価未取得）の場合：
            WS-YEST-PRICE > 0 の場合：
                WS-EVAL-PRICE ← WS-YEST-PRICE（前日終値を使用）
            WS-YEST-PRICE = 0 の場合：
                WS-EVAL-PRICE ← CUSTBAL-TAKE-PRICE（取得単価を使用）
                ※ 新規上場初日等、前日終値も存在しない場合
            E202 時価未取得警告 → 警告ファイルへ書出し・処理継続
            WS-CNT-WARN を +1 する

        【評価損益の計算】
        WS-EVAL-AMT  ← WS-EVAL-PRICE × CUSTBAL-HOLD-QTY（評価金額）
        WS-TAKE-AMT  ← CUSTBAL-TAKE-PRICE × CUSTBAL-HOLD-QTY（取得金額）
        WS-PLEVAL-AMT ← WS-EVAL-AMT - WS-TAKE-AMT（評価損益金額）
            ※ 計算は COMP-3（パック10進数）で行う
            ※ 円未満の端数は切り捨てとする

        【評価損益区分の判定】
        WS-PLEVAL-AMT > 0 の場合：WS-PLEVAL-KBN ← '1'（評価益）
        WS-PLEVAL-AMT = 0 の場合：WS-PLEVAL-KBN ← '0'（損益ゼロ）
        WS-PLEVAL-AMT < 0 の場合：WS-PLEVAL-KBN ← '2'（評価損）

        【評価損益計算結果ファイルへの書出し】
        PLEVAL ファイルへ以下の内容で1件書き出す
            PLEVAL-PROC-DATE    ← WS-PROC-DATE（処理日付）
            PLEVAL-CUST-CODE    ← CUSTBAL-CUST-CODE（顧客コード）
            PLEVAL-STK-CODE     ← CUSTBAL-STK-CODE（銘柄コード）
            PLEVAL-STK-NAME     ← WS-STK-NAME（銘柄名）
            PLEVAL-MARKET-CD    ← WS-STK-MARKET（市場区分コード）
            PLEVAL-HOLD-QTY     ← CUSTBAL-HOLD-QTY（保有数量）
            PLEVAL-TAKE-PRICE   ← CUSTBAL-TAKE-PRICE（取得単価）
            PLEVAL-TAKE-AMT     ← WS-TAKE-AMT（取得金額）
            PLEVAL-EVAL-PRICE   ← WS-EVAL-PRICE（評価単価）
            PLEVAL-EVAL-AMT     ← WS-EVAL-AMT（評価金額）
            PLEVAL-PL-AMT       ← WS-PLEVAL-AMT（評価損益金額）
            PLEVAL-PL-KBN       ← WS-PLEVAL-KBN（評価損益区分）
            PLEVAL-JIKA-STATUS  ← WS-JIKA-STATUS（時価状態）
            → 書出しエラーの場合：E034 評価損益結果書出しエラー → RC=12 処理中断

        WS-CNT-PLEVAL-OUT を +1 する

        【合計金額の累計】
        WS-PLEVAL-KBN = '1'（評価益）の場合：
            WS-AMT-PLEVAL-GAIN ← WS-AMT-PLEVAL-GAIN + WS-PLEVAL-AMT
        WS-PLEVAL-KBN = '2'（評価損）の場合：
            WS-AMT-PLEVAL-LOSS ← WS-AMT-PLEVAL-LOSS + WS-PLEVAL-AMT（絶対値）
```

#### 5.1.4 出力

| 項目 | 内容 |
|-----|------|
| 出力ファイル | PLEVAL（評価損益計算結果ファイル） |
| 出力ファイル | PLWARN（損益計算警告ファイル：E202・E204 警告分） |

#### 5.1.5 条件

| 条件 | 処理 |
|-----|-----|
| 残高ファイル再オープンエラー | E032 → RC=12 処理中断 |
| 残高ファイル読込エラー | E033 → RC=12 処理中断 |
| 保有数量 = 0 | スキップ（評価損益計算不要） |
| 銘柄マスタ未登録 | E204 → 警告ファイルへ書出し・処理継続 |
| 時価未取得（売買停止・ストップ等） | E202 → 警告ファイルへ書出し・前日評価単価または取得単価を使用 |
| 評価損益結果書出しエラー | E034 → RC=12 処理中断 |

---

### 5.2 ステップ7：当日残高ファイルへの評価損益反映

#### 5.2.1 処理概要

| 項目 | 内容 |
|-----|------|
| 処理名 | 当日残高ファイルへの評価損益反映 |
| プログラムID | SECB020 |
| 処理区分 | 主処理 |
| 処理方式 | VSAM KSDS ランダムアクセス（READ/REWRITE） |

#### 5.2.2 入力

| 項目 | 内容 |
|-----|------|
| 入力ファイル | PLEVAL（評価損益計算結果ファイル：ステップ6の出力） |
| 入出力ファイル | CUSTBALO（顧客有価証券残高ファイル：評価損益反映用） |

#### 5.2.3 処理

**(1) 評価損益反映ループ**

```
PLEVAL ファイルを先頭から全件読み込む
    読込ループ：
        PLEVAL レコードを1件読み込む
        → EOF の場合：ループ終了
        → 読込エラーの場合：E035 評価損益結果読込エラー → RC=12 処理中断

        【残高ファイルの更新】
        CUSTBALO ファイルをキー（PLEVAL-CUST-CODE + PLEVAL-STK-CODE）で READ する
        → 正常読込の場合：評価損益関連フィールドを更新する（REWRITE）
            CUSTBALO-EVAL-PRICE   ← PLEVAL-EVAL-PRICE（評価単価）
            CUSTBALO-EVAL-AMT     ← PLEVAL-EVAL-AMT（評価金額）
            CUSTBALO-PLEVAL-AMT   ← PLEVAL-PL-AMT（評価損益金額）
            CUSTBALO-PLEVAL-KBN   ← PLEVAL-PL-KBN（評価損益区分）
            CUSTBALO-JIKA-STATUS  ← PLEVAL-JIKA-STATUS（時価状態）
            CUSTBALO-EVAL-DATE    ← WS-PROC-DATE（評価日付）
            CUSTBALO ファイルを REWRITE する
            → REWRITE エラーの場合：E036 残高ファイル更新エラー → RC=12 処理中断

        → NOT FOUND の場合：
            → E205 残高ファイル不整合エラー → エラーファイルへ書出し・処理継続
            ※ 評価損益計算結果に対応する残高レコードが存在しない場合
            ※ 通常は発生しないが、ステップ6とステップ7の間に残高削除が発生した場合に起こりうる

        → その他 VSAM エラーの場合：E037 VSAM アクセスエラー → RC=12 処理中断

        WS-CNT-CUSTBAL-UPD を +1 する
```

#### 5.2.4 出力

| 項目 | 内容 |
|-----|------|
| 更新ファイル | CUSTBALO（顧客有価証券残高ファイル：評価損益フィールド更新済み） |

#### 5.2.5 条件

| 条件 | 処理 |
|-----|-----|
| PLEVAL 読込エラー | E035 → RC=12 処理中断 |
| CUSTBALO REWRITE エラー | E036 → RC=12 処理中断 |
| CUSTBALO NOT FOUND | E205 → エラーファイルへ書出し・処理継続 |
| CUSTBALO その他 VSAM エラー | E037 → RC=12 処理中断 |

---

### 5.3 ステップ8：月末・年次損益確定処理

#### 5.3.1 処理概要

| 項目 | 内容 |
|-----|------|
| 処理名 | 月末・年次損益確定処理 |
| プログラムID | SECB020 |
| 処理区分 | 月末・年末特殊処理 |
| 処理方式 | 条件付き実行（月末フラグ・年度末フラグによる） |

#### 5.3.2 入力

| 項目 | 内容 |
|-----|------|
| 入力条件 | WS-MONTH-END（月末フラグ）= '1' の場合に月次確定処理を実行する |
| 入力条件 | WS-YEAR-END（年度末フラグ）= '1' の場合に年次確定処理を実行する |
| 入出力ファイル | PLCUM（月次実現損益累計ファイル） |
| 入出力ファイル | PLCUMY（年次実現損益累計ファイル） |

#### 5.3.3 処理

**(1) 月次損益確定処理（月末フラグ = '1' の場合のみ実行）**

```
WS-MONTH-END ≠ '1' の場合：本処理をスキップする

【月次損益確定処理】

(a) 月次損益確定アーカイブファイルの作成
    PLCUM ファイルを全件読み込み、月次損益確定アーカイブファイルへコピーする
    アーカイブファイルのデータセット名：
        PROD.SEC.BAT.ARCH.PLCUM.G（GDG：世代管理データセット）
    → コピーエラーの場合：E038 月次アーカイブ作成エラー → RC=12 処理中断

(b) 月次損益集計テーブルへの登録（DB2）
    PLCUM ファイルを全件読み込み、DB2 テーブル T_PL_MONTH へ登録する
    INSERT INTO T_PL_MONTH (
        PROC_YEAR_MONTH,    ← WS-PROC-DATE の年月部分（YYYYMM）
        CUST_CODE,          ← PLCUM-CUST-CODE
        STK_CODE,           ← PLCUM-STK-CODE
        MONTH_SELL_QTY,     ← PLCUM-MONTH-SELL-QTY
        MONTH_SELL_AMT,     ← PLCUM-MONTH-SELL-AMT
        MONTH_TAKE_AMT,     ← PLCUM-MONTH-TAKE-AMT
        MONTH_PL_AMT,       ← PLCUM-MONTH-PL-AMT
        MONTH_GAIN_AMT,     ← PLCUM-MONTH-GAIN-AMT
        MONTH_LOSS_AMT,     ← PLCUM-MONTH-LOSS-AMT
        CREATE_DATE         ← WS-PROC-DATE
    )
    → DB2 エラーの場合：E302 DB2 INSERT エラー → RC=12 処理中断

(c) 月次実現損益累計ファイルのゼロクリア
    PLCUM ファイルの全レコードを読み込み、累計フィールドをゼロクリアして REWRITE する
        PLCUM-MONTH-SELL-QTY  ← 0
        PLCUM-MONTH-SELL-AMT  ← 0
        PLCUM-MONTH-TAKE-AMT  ← 0
        PLCUM-MONTH-PL-AMT    ← 0
        PLCUM-MONTH-GAIN-AMT  ← 0
        PLCUM-MONTH-LOSS-AMT  ← 0
        PLCUM-FIRST-DATE      ← SPACES（翌月の初回更新時に設定される）
        PLCUM-LAST-UPD-DATE   ← WS-PROC-DATE
    → REWRITE エラーの場合：E039 月次累計クリアエラー → RC=12 処理中断

(d) 月次損益確定完了ログの出力
    処理ログに以下を出力する
        「月次損益確定処理完了 処理年月：YYYYMM 確定件数：NNNNNN件」
```

**(2) 年次損益確定処理（年度末フラグ = '1' の場合のみ実行）**

```
WS-YEAR-END ≠ '1' の場合：本処理をスキップする
※ 年次確定処理は月次確定処理の後に実行する

【年次損益確定処理】

(a) 年次損益確定アーカイブファイルの作成
    PLCUMY ファイルを全件読み込み、年次損益確定アーカイブファイルへコピーする
    アーカイブファイルのデータセット名：
        PROD.SEC.BAT.ARCH.PLCUMY.G（GDG：世代管理データセット）
    → コピーエラーの場合：E040 年次アーカイブ作成エラー → RC=12 処理中断

(b) 年次損益集計テーブルへの登録（DB2）
    PLCUMY ファイルを全件読み込み、DB2 テーブル T_PL_YEAR へ登録する
    INSERT INTO T_PL_YEAR (
        PROC_YEAR,          ← WS-PROC-DATE の年部分（YYYY）
        CUST_CODE,          ← PLCUMY-CUST-CODE
        STK_CODE,           ← PLCUMY-STK-CODE
        YEAR_SELL_QTY,      ← PLCUMY-YEAR-SELL-QTY
        YEAR_SELL_AMT,      ← PLCUMY-YEAR-SELL-AMT
        YEAR_TAKE_AMT,      ← PLCUMY-YEAR-TAKE-AMT
        YEAR_PL_AMT,        ← PLCUMY-YEAR-PL-AMT
        YEAR_GAIN_AMT,      ← PLCUMY-YEAR-GAIN-AMT
        YEAR_LOSS_AMT,      ← PLCUMY-YEAR-LOSS-AMT
        CREATE_DATE         ← WS-PROC-DATE
    )
    → DB2 エラーの場合：E303 DB2 INSERT エラー → RC=12 処理中断

(c) 年次実現損益累計ファイルのゼロクリア
    PLCUMY ファイルの全レコードを読み込み、累計フィールドをゼロクリアして REWRITE する
        PLCUMY-YEAR-SELL-QTY  ← 0
        PLCUMY-YEAR-SELL-AMT  ← 0
        PLCUMY-YEAR-TAKE-AMT  ← 0
        PLCUMY-YEAR-PL-AMT    ← 0
        PLCUMY-YEAR-GAIN-AMT  ← 0
        PLCUMY-YEAR-LOSS-AMT  ← 0
        PLCUMY-FIRST-DATE     ← SPACES（翌年の初回更新時に設定される）
        PLCUMY-LAST-UPD-DATE  ← WS-PROC-DATE
    → REWRITE エラーの場合：E041 年次累計クリアエラー → RC=12 処理中断

(d) 年間取引報告書データ生成フラグのON設定
    帳票出力処理（NBAT050）が参照するパラメータファイルに
    年間取引報告書生成フラグ = '1' を書き込む
    → 書込みエラーの場合：E042 フラグ設定エラー → RC=12 処理中断

(e) 年次損益確定完了ログの出力
    処理ログに以下を出力する
        「年次損益確定処理完了 処理年度：YYYY 確定件数：NNNNNN件」
```

#### 5.3.4 出力

| 項目 | 内容 |
|-----|------|
| 更新ファイル | PLCUM（月次実現損益累計ファイル：月末時のみゼロクリア） |
| 更新ファイル | PLCUMY（年次実現損益累計ファイル：年度末時のみゼロクリア） |
| 出力ファイル | 月次損益確定アーカイブファイル（GDG：月末時のみ） |
| 出力ファイル | 年次損益確定アーカイブファイル（GDG：年度末時のみ） |
| DB2 テーブル | T_PL_MONTH（月次損益集計テーブル：月末時のみ） |
| DB2 テーブル | T_PL_YEAR（年次損益集計テーブル：年度末時のみ） |

#### 5.3.5 条件

| 条件 | 処理 |
|-----|-----|
| 月末フラグ ≠ '1' | 月次確定処理をスキップ |
| 年度末フラグ ≠ '1' | 年次確定処理をスキップ |
| 月次アーカイブ作成エラー | E038 → RC=12 処理中断 |
| DB2 月次 INSERT エラー | E302 → RC=12 処理中断 |
| 月次累計クリアエラー | E039 → RC=12 処理中断 |
| 年次アーカイブ作成エラー | E040 → RC=12 処理中断 |
| DB2 年次 INSERT エラー | E303 → RC=12 処理中断 |
| 年次累計クリアエラー | E041 → RC=12 処理中断 |
| フラグ設定エラー | E042 → RC=12 処理中断 |

---

### 5.4 ステップ9：処理結果集計・ログ出力

#### 5.4.1 処理概要

| 項目 | 内容 |
|-----|------|
| 処理名 | 処理結果集計・ログ出力 |
| プログラムID | SECB020 |
| 処理区分 | 終了処理 |
| 処理方式 | 順次処理 |

#### 5.4.2 入力

| 項目 | 内容 |
|-----|------|
| 入力 | 各処理カウンタ・合計金額（作業領域） |

#### 5.4.3 処理

**(1) 処理結果の集計**

```
以下の集計値を確定する
    WS-CNT-YAKJ-IN      ← 約定ファイル読込件数（合計）
    WS-CNT-YAKJ-SELL    ← 売付約定抽出件数
    WS-CNT-PLREAL-OUT   ← 実現損益計算結果出力件数
    WS-CNT-PLEVAL-OUT   ← 評価損益計算結果出力件数
    WS-CNT-CUSTBAL-IN   ← 残高ファイル読込件数
    WS-CNT-CUSTBAL-UPD  ← 残高ファイル更新件数
    WS-CNT-ERR          ← エラー件数（合計）
    WS-CNT-WARN         ← 警告件数（合計）
    WS-AMT-PLREAL-GAIN  ← 実現益合計金額
    WS-AMT-PLREAL-LOSS  ← 実現損合計金額
    WS-AMT-PLEVAL-GAIN  ← 評価益合計金額
    WS-AMT-PLEVAL-LOSS  ← 評価損合計金額
```

**(2) 処理結果ログの出力**

```
NBAT020L ファイルへ以下の内容を出力する

    ─────────────────────────────────────────────────────
    NBAT020 損益計算処理 処理結果ログ
    処理日付：YYYYMMDD
    処理開始時刻：HH:MM:SS
    処理終了時刻：HH:MM:SS
    ─────────────────────────────────────────────────────
    【入力件数】
    約定ファイル読込件数    ：NNNNNNNN 件
    売付約定抽出件数        ：NNNNNNNN 件
    残高ファイル読込件数    ：NNNNNNNN 件
    ─────────────────────────────────────────────────────
    【出力件数】
    実現損益計算結果出力件数：NNNNNNNN 件
    評価損益計算結果出力件数：NNNNNNNN 件
    残高ファイル更新件数    ：NNNNNNNN 件
    ─────────────────────────────────────────────────────
    【損益集計】
    実現益合計金額          ：NNNNNNNNNNNN 円
    実現損合計金額          ：NNNNNNNNNNNN 円
    実現損益合計金額（純額）：NNNNNNNNNNNN 円
    評価益合計金額          ：NNNNNNNNNNNN 円
    評価損合計金額          ：NNNNNNNNNNNN 円
    評価損益合計金額（純額）：NNNNNNNNNNNN 円
    ─────────────────────────────────────────────────────
    【エラー・警告】
    エラー件数              ：NNNNNN 件
    警告件数                ：NNNNNN 件
    ─────────────────────────────────────────────────────
    【月末・年次処理】
    月末処理                ：実行 / 未実行
    年次処理                ：実行 / 未実行
    ─────────────────────────────────────────────────────
    処理結果                ：正常終了 / 警告終了 / エラー終了
    復帰コード              ：RC=N
    ─────────────────────────────────────────────────────
```

**(3) WTO メッセージの出力**

```
処理結果に応じて以下の WTO メッセージをオペレータコンソールへ出力する

    正常終了（RC=0）の場合：
        SECB020I NBAT020 NORMAL END. DATE=YYYYMMDD RC=0000

    警告終了（RC=4）の場合：
        SECB020W NBAT020 WARNING END. DATE=YYYYMMDD RC=0004 WARN=NNNNNN

    エラー終了（RC=8）の場合：
        SECB020E NBAT020 ERROR END. DATE=YYYYMMDD RC=0008 ERR=NNNNNN

    異常終了（RC=12）の場合：
        SECB020A NBAT020 ABEND. DATE=YYYYMMDD RC=0012 ERR=NNNNNN
```

**(4) 復帰コードの設定**

```
WS-CNT-ERR = 0 かつ WS-CNT-WARN = 0 の場合：
    RETURN-CODE ← 0（正常終了）

WS-CNT-ERR = 0 かつ WS-CNT-WARN > 0 の場合：
    RETURN-CODE ← 4（警告終了）

WS-CNT-ERR > 0 かつ WS-CNT-ERR ≤ 100 の場合：
    RETURN-CODE ← 8（エラー終了：エラー件数が許容範囲内）

WS-CNT-ERR > 100 の場合：
    RETURN-CODE ← 12（異常終了：エラー件数が許容範囲超過）
    ※ エラー件数が100件を超えた場合は、データ異常の可能性があるため異常終了とする
```

#### 5.4.4 出力

| 項目 | 内容 |
|-----|------|
| 出力ファイル | NBAT020L（処理結果ログファイル） |
| コンソール出力 | WTO メッセージ（処理結果） |
| 復帰コード | RETURN-CODE（0/4/8/12） |

#### 5.4.5 条件

| 条件 | 処理 |
|-----|-----|
| エラー件数 = 0、警告件数 = 0 | RC=0（正常終了） |
| エラー件数 = 0、警告件数 > 0 | RC=4（警告終了） |
| エラー件数 1〜100 件 | RC=8（エラー終了） |
| エラー件数 101 件以上 | RC=12（異常終了） |

---

### 5.5 ステップ10：終了処理

#### 5.5.1 処理概要

| 項目 | 内容 |
|-----|------|
| 処理名 | 終了処理 |
| プログラムID | SECB020 |
| 処理区分 | 終了処理 |
| 処理方式 | 順次処理 |

#### 5.5.2 処理

```
以下のファイルを順次クローズする
    YAKJIN   → クローズ
    CUSTBAL  → クローズ
    CUSTBALO → クローズ
    STKMST   → クローズ
    JIKAMST  → クローズ
    PLCUM    → クローズ
    PLCUMY   → クローズ
    PLREAL   → クローズ
    PLEVAL   → クローズ
    PLERR    → クローズ
    PLWARN   → クローズ
    NBAT020L → クローズ
    YAKSWRK  → クローズ
    YAKSWK2  → クローズ

DB2 接続を切断する（DISCONNECT）

STOP RUN を実行する
```

---

*以上（第3分冊）　第4分冊へ続く*