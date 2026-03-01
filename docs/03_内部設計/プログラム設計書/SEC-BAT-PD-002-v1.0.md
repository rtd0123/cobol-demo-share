# 損益計算処理 プログラム設計書

| 項目 | 内容 |
|-----|------|
| ドキュメントID | SEC-BAT-PD-002 |
| ドキュメント名 | 損益計算処理 プログラム設計書 |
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

## 第1章 プログラム概要

| 項目 | 内容 |
|-----|------|
| プログラムID | SECB020 |
| プログラム名 | 損益計算処理 |
| 処理概要 | 毎営業日の夜間バッチにおいて、残高更新処理（NBAT010）の正常終了後に起動され、顧客の実現損益および評価損益を計算する処理。実現損益は当日売付約定の売付加重平均単価と取得単価の差額から算出し、評価損益は当日終値と取得単価の差額から算出する。計算結果は月次・年次累計ファイルに加算更新し、月末・年度末には確定処理（DB2登録・ゼロクリア）を実行する。取得単価ゼロエラー（E201）・残高なし売付エラー（E203）はエラーファイルに書き出して処理継続。エラー件数が100件を超えた場合は処理中断。時価未取得（E202）・銘柄マスタ未登録（E204）は警告として記録し処理継続。 |
| 対応機能設計書 | SEC-BAT-FD-002（第1〜4分冊） |
| 対応ジョブID | NBAT020 |

---

## 第2章 入出力ファイル一覧

### 2.1 入力ファイル

| DDName | ファイル論理名 | レコード形式 | レコード長 | 処理種別 | 参照先 |
|-------|------------|-----------|---------|---------|-------|
| YAKJIN | 約定ファイル（当日受渡分） | FB | 200バイト | 入力 | SEC-BAT-LD-001 |
| CUSTBAL | 顧客有価証券残高ファイル（当日確定分） | VSAM KSDS | 160バイト | 入力 | SEC-BAT-LD-002 |
| STKMST | 銘柄マスタファイル | VSAM KSDS | 80バイト | 入力 | SEC-BAT-LD-007 |
| JIKAMST | 時価データファイル（当日終値） | FB | 60バイト | 入力 | SEC-BAT-LD-013 |
| NBATPRM | 夜間バッチパラメータファイル | FB | 80バイト | 入力 | SEC-BAT-LD-009 |

### 2.2 入出力ファイル

| DDName | ファイル論理名 | レコード形式 | レコード長 | 処理種別 | 参照先 |
|-------|------------|-----------|---------|---------|-------|
| PLCUM | 月次実現損益累計ファイル | VSAM KSDS | 120バイト | 入出力 | SEC-BAT-LD-014 |
| PLCUMY | 年次実現損益累計ファイル | VSAM KSDS | 120バイト | 入出力 | SEC-BAT-LD-015 |
| CUSTBALO | 顧客有価証券残高ファイル（評価損益反映用） | VSAM KSDS | 160バイト | 入出力 | SEC-BAT-LD-002 |

### 2.3 出力ファイル

| DDName | ファイル論理名 | レコード形式 | レコード長 | 処理種別 | 参照先 |
|-------|------------|-----------|---------|---------|-------|
| PLREAL | 実現損益計算結果ファイル | FB | 100バイト | 出力 | SEC-BAT-LD-003 |
| PLEVAL | 評価損益計算結果ファイル | FB | 120バイト | 出力 | SEC-BAT-LD-016 |
| PLERR | 損益計算エラーファイル | FB | 120バイト | 出力 | SEC-BAT-LD-017 |
| PLWARN | 損益計算警告ファイル | FB | 120バイト | 出力 | SEC-BAT-LD-018 |
| NBAT020L | 処理結果ログファイル | FB | 133バイト | 出力 | SEC-BAT-LD-019 |

### 2.4 ワークファイル

| DDName | ファイル論理名 | レコード形式 | レコード長 | 用途 |
|-------|------------|-----------|---------|-----|
| YAKSWRK | 売付約定ソートワークファイル | FB | 80バイト | 売付約定データのソート処理用一時ファイル |
| YAKSWK2 | 売付約定集計ワークファイル | FB | 80バイト | 顧客・銘柄単位に集計した売付約定データ |

---

## 第3章 使用テーブル（DB2）

| テーブル名 | 論理名 | アクセス種別 | 用途 |
|---------|-------|-----------|-----|
| T_BIZDAY | 営業日マスタテーブル | SELECT | 処理日付の営業日確認 |
| T_PL_MONTH | 月次損益集計テーブル | INSERT | 月末確定時の月次損益登録 |
| T_PL_YEAR | 年次損益集計テーブル | INSERT | 年度末確定時の年次損益登録 |

---

## 第4章 プログラム構造

### 4.1 DIVISION構成

| DIVISION | 主な内容 |
|---------|---------|
| IDENTIFICATION DIVISION | プログラムID（SECB020）・作成日・作成者 |
| ENVIRONMENT DIVISION | ファイル制御（SELECT/ASSIGN）：入出力14ファイル |
| DATA DIVISION | FILE SECTION（FD）・WORKING-STORAGE SECTION |
| PROCEDURE DIVISION | 主処理段落群（0000〜9900） |

### 4.2 主要段落一覧

| 段落番号 | 段落名 | 処理概要 |
|--------|-------|---------|
| 0000 | MAIN-PROCESS | メイン処理（全体制御） |
| 1000 | INIT-PROCESS | 初期処理（カウンタ初期化・開始時刻取得） |
| 1100 | READ-NBATPRM | パラメータファイル読込・処理日付確認 |
| 2000 | OPEN-FILES | 全ファイルオープン |
| 3000 | LOAD-MASTERS | マスタデータ読込（銘柄マスタ・時価テーブル展開） |
| 3100 | LOAD-STK-MST | 銘柄マスタテーブル展開 |
| 3200 | LOAD-JIKA-TBL | 時価テーブル展開 |
| 4000 | EXTRACT-SELL | 売付約定データ抽出（YAKSWRK書出し） |
| 4300 | AGGREGATE-SELL | 売付約定集計（顧客・銘柄単位） |
| 4310 | WRITE-AGG | 集計結果書出し（加重平均単価計算） |
| 5000 | CALC-PLREAL | 実現損益計算（マッチング処理制御） |
| 5300 | MATCH-CASE1 | マッチングケース1（残高なし売付：E203） |
| 5400 | MATCH-CASE2 | マッチングケース2（当日売付なし：スキップ） |
| 5500 | MATCH-CASE3 | マッチングケース3（両ファイル一致：損益計算） |
| 5600 | WRITE-PLREAL | 実現損益計算結果ファイル書出し |
| 5700 | WRITE-PLERR | エラーファイル書出し |
| 6000 | UPDATE-PLCUM | 月次実現損益累計ファイル更新 |
| 6010 | WRITE-PLCUM-NEW | 月次累計新規レコード書出し |
| 6020 | REWRITE-PLCUM | 月次累計既存レコード更新 |
| 6100 | UPDATE-PLCUMY | 年次実現損益累計ファイル更新 |
| 6110 | WRITE-PLCUMY-NEW | 年次累計新規レコード書出し |
| 6120 | REWRITE-PLCUMY | 年次累計既存レコード更新 |
| 7000 | CALC-PLEVAL | 評価損益計算（全保有銘柄） |
| 7100 | SEARCH-JIKA-TBL | 時価テーブル検索 |
| 7200 | SEARCH-STK-TBL | 銘柄マスタテーブル検索 |
| 7300 | WRITE-PLEVAL | 評価損益計算結果ファイル書出し |
| 7400 | WRITE-PLWARN | 警告ファイル書出し |
| 8000 | UPDATE-CUSTBALO | 残高ファイルへの評価損益反映 |
| 8100 | MONTH-END-PROCESS | 月次損益確定処理（月末フラグ=1時のみ） |
| 8200 | YEAR-END-PROCESS | 年次損益確定処理（年度末フラグ=1時のみ） |
| 9000 | WRITE-RESULT-LOG | 処理結果ログ出力 |
| 9100 | CLOSE-FILES | 全ファイルクローズ |
| 9200 | END-PROCESS | 終了処理（復帰コード設定・STOP RUN） |
| 9300 | DB-ERROR | DB2エラー処理（RC=12） |
| 9400 | FILE-ERROR | ファイルエラー処理（RC=12） |
| 9900 | ABEND-PROCESS | 異常終了処理（RC=16） |
---

## 第5章 処理フロー

### 5.1 主処理フロー（0000-MAIN-PROCESS）

```
0000-MAIN-PROCESS:
    PERFORM 1000-INIT-PROCESS
    PERFORM 1100-READ-NBATPRM
    PERFORM 2000-OPEN-FILES
    PERFORM 3000-LOAD-MASTERS
    【売付約定抽出ループ】
    PERFORM 4000-EXTRACT-SELL
        UNTIL WS-YAKJIN-EOF = '1'
    【売付約定集計】
    PERFORM 4300-AGGREGATE-SELL
    【実現損益計算（マッチングループ）】
    READ YAKSWK2 先頭レコード
    READ CUSTBAL 先頭レコード
    PERFORM 5000-CALC-PLREAL
        UNTIL WS-YAKSWK2-EOF = '1' AND WS-CUSTBAL-EOF = '1'
    【月次・年次累計更新】
    PERFORM 6000-UPDATE-PLCUM
    PERFORM 6100-UPDATE-PLCUMY
    【評価損益計算（CUSTBAL再オープン）】
    CLOSE CUSTBAL → OPEN INPUT CUSTBAL
    PERFORM 7000-CALC-PLEVAL
        UNTIL WS-CUSTBAL-EOF = '1'
    【残高ファイルへの評価損益反映（PLEVAL再オープン）】
    CLOSE PLEVAL → OPEN INPUT PLEVAL
    PERFORM 8000-UPDATE-CUSTBALO
        UNTIL WS-PLEVAL-EOF = '1'
    【月末・年次確定処理（フラグ判定）】
    IF WS-MONTH-END = '1'
        PERFORM 8100-MONTH-END-PROCESS
    END-IF
    IF WS-YEAR-END = '1'
        PERFORM 8200-YEAR-END-PROCESS
    END-IF
    【終了処理】
    PERFORM 9000-WRITE-RESULT-LOG
    PERFORM 9100-CLOSE-FILES
    PERFORM 9200-END-PROCESS
    STOP RUN.
```

### 5.2 初期処理（1000-INIT-PROCESS / 1100-READ-NBATPRM）

```
1000-INIT-PROCESS:
    各処理カウンタをゼロ初期化
        WS-CNT-YAKJ-IN / WS-CNT-YAKJ-SELL
        WS-CNT-PLREAL-OUT / WS-CNT-PLEVAL-OUT
        WS-CNT-CUSTBAL-IN / WS-CNT-CUSTBAL-UPD
        WS-CNT-ERR / WS-CNT-WARN
        WS-AMT-PLREAL-GAIN / WS-AMT-PLREAL-LOSS
        WS-AMT-PLEVAL-GAIN / WS-AMT-PLEVAL-LOSS
    各EOFフラグを '0' に初期化
    処理開始時刻を取得（FUNCTION CURRENT-DATE）

1100-READ-NBATPRM:
    OPEN INPUT NBATPRM
        → オープン失敗：E001 → 9400-FILE-ERROR（RC=12）
    READ NBATPRM 先頭レコード
        → 読込失敗：E001 → 9400-FILE-ERROR（RC=12）
    WS-PROC-DATE    ← NBATPRM-PROC-DATE
    WS-MONTH-END    ← NBATPRM-MONTH-END-FLG
    WS-YEAR-END     ← NBATPRM-YEAR-END-FLG
    CLOSE NBATPRM
    DB2: SELECT COUNT(*) FROM T_BIZDAY
         WHERE BIZDAY_DATE = :WS-PROC-DATE AND BIZDAY_FLG = '1'
        → SQLCODE < 0：E301 → 9300-DB-ERROR（RC=12）
        → 件数 = 0：E002 → 9400-FILE-ERROR（RC=12）
```

### 5.3 ファイルオープン（2000-OPEN-FILES）

```
2000-OPEN-FILES:
    OPEN INPUT  YAKJIN   → 失敗：E003 → 9400-FILE-ERROR
    OPEN INPUT  CUSTBAL  → 失敗：E004 → 9400-FILE-ERROR
    OPEN INPUT  STKMST   → 失敗：E005 → 9400-FILE-ERROR
    OPEN INPUT  JIKAMST  → 失敗：E006 → 9400-FILE-ERROR
    OPEN I-O    PLCUM    → 失敗：E007 → 9400-FILE-ERROR
    OPEN I-O    PLCUMY   → 失敗：E008 → 9400-FILE-ERROR
    OPEN OUTPUT PLREAL   → 失敗：E009 → 9400-FILE-ERROR
    OPEN OUTPUT PLEVAL   → 失敗：E010 → 9400-FILE-ERROR
    OPEN OUTPUT PLERR    → 失敗：E011 → 9400-FILE-ERROR
    OPEN OUTPUT PLWARN   → 失敗：E012 → 9400-FILE-ERROR
    OPEN OUTPUT NBAT020L → 失敗：E013 → 9400-FILE-ERROR
    OPEN OUTPUT YAKSWRK  → 失敗：E014 → 9400-FILE-ERROR
    OPEN I-O    CUSTBALO （CUSTBAL と同一VSAM）
```

### 5.4 マスタデータ読込（3000-LOAD-MASTERS）

```
3100-LOAD-STK-MST:
    WS-STK-TBL-CNT ← 0
    STKMST 全件読込ループ:
        READ STKMST
            AT END: ループ終了
            NOT AT END:
                WS-STK-TBL-CNT + 1
                WS-STK-TBL-CNT > 5000 → E016 → 9400-FILE-ERROR
                WS-STK-TBL（I）に銘柄コード・銘柄名・市場区分・売買単位・状態を格納
    WS-STK-TBL-CNT = 0 → E015 → 9400-FILE-ERROR

3200-LOAD-JIKA-TBL:
    WS-JIKA-TBL-CNT ← 0
    JIKAMST 全件読込ループ:
        READ JIKAMST
            AT END: ループ終了
            NOT AT END:
                WS-JIKA-TBL-CNT + 1
                WS-JIKA-TBL-CNT > 5000 → E018 → 9400-FILE-ERROR
                WS-JIKA-TBL（I）に銘柄コード・当日終値・前日終値・時価状態を格納
    WS-JIKA-TBL-CNT = 0 → E017 → 9400-FILE-ERROR
```

### 5.5 売付約定抽出・集計（4000-EXTRACT-SELL / 4300-AGGREGATE-SELL）

```
4000-EXTRACT-SELL:（YAKJIN-EOF = '1' になるまでループ）
    READ YAKJIN
        AT END: WS-YAKJIN-EOF ← '1'
        NOT AT END:
            WS-CNT-YAKJ-IN + 1
            以下の条件をすべて満たす場合 YAKSWRK へ書出し:
                YAKJIN-BAIBAI-KBN = '2'（売付）
                YAKJIN-UKEWATASHI-DATE = WS-PROC-DATE
                YAKJIN-STATUS = '1'（確定）
            WS-CNT-YAKJ-SELL + 1

4300-AGGREGATE-SELL:
    CLOSE YAKSWRK
    SORT YAKSWRK → YAKSWK2
        第1キー：顧客コード 昇順
        第2キー：銘柄コード 昇順
        第3キー：約定日 昇順
        → ソートエラー：E020 → 9400-FILE-ERROR
    OPEN INPUT YAKSWK2
    グループブレーク処理（顧客コード・銘柄コード単位）:
        同一グループ内の売付数量・売付金額・約定件数を集計
        グループ変わり時に 4310-WRITE-AGG を実行

4310-WRITE-AGG:
    YAKSWK2-AGG-AVG-PRICE ←
        WS-AGG-SELL-AMT ÷ WS-AGG-SELL-QTY（円未満切り捨て）
        ON SIZE ERROR → E900 → 9900-ABEND-PROCESS
    集計レコードを YAKSWK2 へ書出し
```

### 5.6 実現損益計算（5000-CALC-PLREAL）

```
5000-CALC-PLREAL:（マッチングループ制御）
    EVALUATE TRUE
        WHEN 両ファイルEOF
            → ループ終了（CONTINUE）
        WHEN YAKSWK2のみ存在（残高なし）
            → PERFORM 5300-MATCH-CASE1
        WHEN CUSTBALのみ存在（売付なし）
            → PERFORM 5400-MATCH-CASE2
        WHEN キー一致（両ファイル存在）
            → PERFORM 5500-MATCH-CASE3
    END-EVALUATE

5300-MATCH-CASE1:（残高なし売付：E203）
    E203 エラー → 5700-WRITE-PLERR
    WS-CNT-ERR + 1
    WS-CNT-ERR > 100 → E202 → 9400-FILE-ERROR（処理中断）
    READ YAKSWK2 次レコード

5400-MATCH-CASE2:（当日売付なし：スキップ）
    READ CUSTBAL 次レコード

5500-MATCH-CASE3:（両ファイル一致：実現損益計算）
    CUSTBAL-TAKE-PRICE = 0 の場合:
        E201 エラー → 5700-WRITE-PLERR
        WS-CNT-ERR + 1
        WS-CNT-ERR > 100 → E202 → 9400-FILE-ERROR
    CUSTBAL-TAKE-PRICE > 0 の場合:
        WS-PLREAL-AMT ←
            (YAKSWK2-AGG-AVG-PRICE - CUSTBAL-TAKE-PRICE)
            × YAKSWK2-AGG-SELL-QTY
            ON SIZE ERROR → E901 → 9900-ABEND-PROCESS
        損益区分判定:
            WS-PLREAL-AMT > 0 → WS-PLREAL-KBN ← '1'（売却益）
            WS-PLREAL-AMT = 0 → WS-PLREAL-KBN ← '0'（損益ゼロ）
            WS-PLREAL-AMT < 0 → WS-PLREAL-KBN ← '2'（売却損）
        PERFORM 5600-WRITE-PLREAL
    READ YAKSWK2 次レコード
    READ CUSTBAL 次レコード
```

### 5.7 実現損益累計更新（6000-UPDATE-PLCUM / 6100-UPDATE-PLCUMY）

```
6000-UPDATE-PLCUM:
    CLOSE PLREAL → OPEN INPUT PLREAL
    PLREAL 全件読込ループ:
        READ PLCUM KEY IS PLREAL-CUST-CODE PLREAL-STK-CODE
            INVALID KEY（新規）:
                → 6010-WRITE-PLCUM-NEW（WRITE）
                → 失敗：E027 → 9400-FILE-ERROR
            NOT INVALID KEY（既存）:
                → 6020-REWRITE-PLCUM（REWRITE）
                → 失敗：E026 → 9400-FILE-ERROR
            その他VSAMエラー → E028 → 9400-FILE-ERROR

6100-UPDATE-PLCUMY:
    CLOSE PLREAL → OPEN INPUT PLREAL（再読込）
    PLREAL 全件読込ループ:
        READ PLCUMY KEY IS PLREAL-CUST-CODE PLREAL-STK-CODE
            INVALID KEY（新規）:
                → 6110-WRITE-PLCUMY-NEW（WRITE）
                → 失敗：E030 → 9400-FILE-ERROR
            NOT INVALID KEY（既存）:
                → 6120-REWRITE-PLCUMY（REWRITE）
                → 失敗：E029 → 9400-FILE-ERROR
            その他VSAMエラー → E031 → 9400-FILE-ERROR
```

### 5.8 評価損益計算（7000-CALC-PLEVAL）

```
7000-CALC-PLEVAL:（CUSTBAL-EOF = '1' になるまでループ）
    READ CUSTBAL
        AT END: WS-CUSTBAL-EOF ← '1'
        NOT AT END:
            WS-CNT-CUSTBAL-IN + 1
            CUSTBAL-HOLD-QTY = 0 → スキップ（次レコードへ）
            PERFORM 7200-SEARCH-STK-TBL（銘柄マスタ検索）
            PERFORM 7100-SEARCH-JIKA-TBL（時価テーブル検索）
            評価単価の決定:
                WS-JIKA-STATUS = '0'（通常）
                    → WS-EVAL-PRICE ← WS-TODAY-PRICE
                WS-JIKA-STATUS = '1'（ストップ高）
                    → WS-EVAL-PRICE ← WS-TODAY-PRICE
                    → E202 警告 → 7400-WRITE-PLWARN
                WS-JIKA-STATUS = '2'（ストップ安）
                    → WS-EVAL-PRICE ← WS-TODAY-PRICE
                    → E202 警告 → 7400-WRITE-PLWARN
                WS-JIKA-STATUS = '3'（売買停止）
                    → WS-EVAL-PRICE ← CUSTBAL-EVAL-PRICE（前日評価単価）
                    → E202 警告 → 7400-WRITE-PLWARN
                WS-JIKA-STATUS = '9'（時価未取得）
                    → WS-YEST-PRICE > 0:
                        WS-EVAL-PRICE ← WS-YEST-PRICE（前日終値）
                    → WS-YEST-PRICE = 0:
                        WS-EVAL-PRICE ← CUSTBAL-TAKE-PRICE（取得単価）
                    → E202 警告 → 7400-WRITE-PLWARN
            WS-EVAL-AMT  ← WS-EVAL-PRICE × CUSTBAL-HOLD-QTY
                ON SIZE ERROR → E903 → 9900-ABEND-PROCESS
            WS-TAKE-AMT  ← CUSTBAL-TAKE-PRICE × CUSTBAL-HOLD-QTY
                ON SIZE ERROR → E904 → 9900-ABEND-PROCESS
            WS-PLEVAL-AMT ← WS-EVAL-AMT - WS-TAKE-AMT
            損益区分判定:
                WS-PLEVAL-AMT > 0 → WS-PLEVAL-KBN ← '1'（評価益）
                WS-PLEVAL-AMT = 0 → WS-PLEVAL-KBN ← '0'（損益ゼロ）
                WS-PLEVAL-AMT < 0 → WS-PLEVAL-KBN ← '2'（評価損）
            PERFORM 7300-WRITE-PLEVAL

7100-SEARCH-JIKA-TBL:
    WS-JIKA-TBL を線形検索（銘柄コード一致）
    見つかった場合: WS-JIKA-STATUS / WS-TODAY-PRICE / WS-YEST-PRICE を設定
    見つからない場合: WS-JIKA-STATUS ← '9' / 各価格 ← 0

7200-SEARCH-STK-TBL:
    WS-STK-TBL を線形検索（銘柄コード一致）
    見つかった場合: WS-FOUND-STK-NAME / WS-FOUND-STK-MARKET を設定
    見つからない場合: E204 警告 → 7400-WRITE-PLWARN
                      WS-FOUND-STK-NAME ← SPACES / WS-FOUND-STK-MARKET ← '9'
```

### 5.9 残高ファイル評価損益反映（8000-UPDATE-CUSTBALO）

```
8000-UPDATE-CUSTBALO:（PLEVAL-EOF = '1' になるまでループ）
    READ PLEVAL
        AT END: WS-PLEVAL-EOF ← '1'
        NOT AT END:
            READ CUSTBALO KEY IS PLEVAL-CUST-CODE PLEVAL-STK-CODE
                INVALID KEY（NOT FOUND）:
                    → E205 エラー → 5700-WRITE-PLERR
                    → WS-CNT-ERR + 1
                NOT INVALID KEY（正常）:
                    CUSTBALO-EVAL-PRICE  ← PLEVAL-EVAL-PRICE
                    CUSTBALO-EVAL-AMT    ← PLEVAL-EVAL-AMT
                    CUSTBALO-PLEVAL-AMT  ← PLEVAL-PL-AMT
                    CUSTBALO-PLEVAL-KBN  ← PLEVAL-PL-KBN
                    CUSTBALO-JIKA-STATUS ← PLEVAL-JIKA-STATUS
                    CUSTBALO-EVAL-DATE   ← WS-PROC-DATE
                    REWRITE CUSTBALO-RECORD
                    → 失敗：E036 → 9400-FILE-ERROR
                    WS-CNT-CUSTBAL-UPD + 1
                その他VSAMエラー → E037 → 9400-FILE-ERROR
```

### 5.10 月末・年次損益確定処理（8100 / 8200）

```
8100-MONTH-END-PROCESS:（WS-MONTH-END = '1' の場合のみ実行）
    DB2: INSERT INTO T_PL_MONTH
         SELECT SUBSTR(:WS-PROC-DATE,1,6), CUST_CODE, STK_CODE,
                MONTH_SELL_QTY, MONTH_SELL_AMT, MONTH_TAKE_AMT,
                MONTH_PL_AMT, MONTH_GAIN_AMT, MONTH_LOSS_AMT,
                :WS-PROC-DATE
         FROM PLCUM_VIEW
        → SQLCODE < 0：E302 → 9300-DB-ERROR
    PLCUM 全件読込・累計フィールドをゼロクリア・REWRITE
        → 失敗：E039 → 9400-FILE-ERROR
    DISPLAY 'SECB020M NBAT020 MONTH-END PROC COMPLETE. '
            WS-PROC-DATE(1:6) UPON CONSOLE

8200-YEAR-END-PROCESS:（WS-YEAR-END = '1' の場合のみ実行）
    DB2: INSERT INTO T_PL_YEAR
         SELECT SUBSTR(:WS-PROC-DATE,1,4), CUST_CODE, STK_CODE,
                YEAR_SELL_QTY, YEAR_SELL_AMT, YEAR_TAKE_AMT,
                YEAR_PL_AMT, YEAR_GAIN_AMT, YEAR_LOSS_AMT,
                :WS-PROC-DATE
         FROM PLCUMY_VIEW
        → SQLCODE < 0：E303 → 9300-DB-ERROR
    PLCUMY 全件読込・累計フィールドをゼロクリア・REWRITE
        → 失敗：E041 → 9400-FILE-ERROR
    DISPLAY 'SECB020Y NBAT020 YEAR-END PROC COMPLETE. '
            WS-PROC-DATE(1:4) UPON CONSOLE
```

### 5.11 終了処理（9000〜9400）

```
9000-WRITE-RESULT-LOG:
    NBAT020L へ処理結果ログを出力
        処理日付・開始/終了時刻
        入力件数（約定・売付・残高）
        出力件数（実現損益・評価損益・残高更新）
        損益集計（実現益/損・評価益/損）
        エラー件数・警告件数
        月末/年次処理実行有無
        処理結果・復帰コード

9100-CLOSE-FILES:
    CLOSE YAKJIN CUSTBAL CUSTBALO STKMST JIKAMST
    CLOSE PLCUM PLCUMY PLREAL PLEVAL
    CLOSE PLERR PLWARN NBAT020L YAKSWRK YAKSWK2

9200-END-PROCESS:
    EVALUATE TRUE
        WHEN WS-CNT-ERR > 100 → RETURN-CODE ← 12
        WHEN WS-CNT-ERR > 0   → RETURN-CODE ← 8
        WHEN WS-CNT-WARN > 0  → RETURN-CODE ← 4
        WHEN OTHER             → RETURN-CODE ← 0
    END-EVALUATE
    STOP RUN

9300-DB-ERROR:
    DISPLAY 'SECB020E DB2 ERROR SQLCODE=' WS-SQLCODE-DISP
            ' ERRCODE=' WS-ERR-CODE UPON CONSOLE
    PERFORM 9100-CLOSE-FILES
    MOVE 12 TO RETURN-CODE
    STOP RUN

9400-FILE-ERROR:
    DISPLAY 'SECB020E FILE ERROR ERRCODE=' WS-ERR-CODE
            UPON CONSOLE
    PERFORM 9100-CLOSE-FILES
    MOVE 12 TO RETURN-CODE
    STOP RUN

9900-ABEND-PROCESS:
    DISPLAY 'SECB020A ABEND ' WS-ERR-CODE UPON CONSOLE
    MOVE 16 TO RETURN-CODE
    STOP RUN
```
---

## 第6章 主要処理ロジック

### 6.1 実現損益計算式

```
【売付加重平均単価の計算】
売付加重平均単価 ＝ 売付金額合計 ÷ 売付数量合計
    ※ 円未満切り捨て（COMPUTE ... ON SIZE ERROR）

【実現損益金額の計算】
実現損益金額 ＝（売付加重平均単価 － 取得単価）× 売付数量合計
    ※ COMP-3（パック10進数）で計算
    ※ 最大桁数：単価9桁 × 数量7桁 ＝ 16桁
    ※ ON SIZE ERROR → E901 → 9900-ABEND-PROCESS（RC=16）

【損益区分】
    実現損益金額 > 0 → '1'（売却益）
    実現損益金額 = 0 → '0'（損益ゼロ）
    実現損益金額 < 0 → '2'（売却損）
```

### 6.2 評価損益計算式

```
【評価金額の計算】
評価金額 ＝ 評価単価 × 保有数量
    ※ ON SIZE ERROR → E903 → 9900-ABEND-PROCESS

【取得金額の計算】
取得金額 ＝ 取得単価 × 保有数量
    ※ ON SIZE ERROR → E904 → 9900-ABEND-PROCESS

【評価損益金額の計算】
評価損益金額 ＝ 評価金額 － 取得金額

【評価単価の決定ルール】
    時価状態 '0'（通常）      → 当日終値を使用
    時価状態 '1'（ストップ高） → ストップ高値を使用（E202警告）
    時価状態 '2'（ストップ安） → ストップ安値を使用（E202警告）
    時価状態 '3'（売買停止）  → 前日評価単価を使用（E202警告）
    時価状態 '9'（時価未取得） → 前日終値を使用（前日終値=0の場合は取得単価）（E202警告）
    時価テーブルに存在しない  → 取得単価を使用（E202警告）

【損益区分】
    評価損益金額 > 0 → '1'（評価益）
    評価損益金額 = 0 → '0'（損益ゼロ）
    評価損益金額 < 0 → '2'（評価損）
```

### 6.3 月次・年次損益確定処理ロジック

```
【月次確定処理（月末フラグ = '1' の場合のみ）】
(1) DB2 T_PL_MONTH テーブルへ月次損益データを INSERT
    キー：処理年月（YYYYMM）+ 顧客コード + 銘柄コード
(2) PLCUM ファイルの累計フィールドをゼロクリア（REWRITE）
    対象フィールド：MONTH-SELL-QTY / MONTH-SELL-AMT / MONTH-TAKE-AMT
                    MONTH-PL-AMT / MONTH-GAIN-AMT / MONTH-LOSS-AMT
(3) コンソールへ完了メッセージを出力（SECB020M）

【年次確定処理（年度末フラグ = '1' の場合のみ）】
(1) DB2 T_PL_YEAR テーブルへ年次損益データを INSERT
    キー：処理年（YYYY）+ 顧客コード + 銘柄コード
(2) PLCUMY ファイルの累計フィールドをゼロクリア（REWRITE）
    対象フィールド：YEAR-SELL-QTY / YEAR-SELL-AMT / YEAR-TAKE-AMT
                    YEAR-PL-AMT / YEAR-GAIN-AMT / YEAR-LOSS-AMT
(3) コンソールへ完了メッセージを出力（SECB020Y）
※ 年次確定処理は月次確定処理の後に実行する
```

---

## 第7章 エラー処理

### 7.1 エラーコード一覧

#### 7.1.1 ファイルエラー（E001〜E042）

| エラーコード | エラー名称 | 発生条件 | 処理方式 | 復帰コード |
|-----------|---------|---------|---------|---------|
| E001 | パラメータエラー | パラメータファイルの形式不正・値域不正 | 致命的エラー | RC=12 |
| E002 | 非営業日エラー | 処理日付が営業日マスタに存在しない | 致命的エラー | RC=12 |
| E003 | ファイルオープンエラー（YAKJIN） | 約定ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E004 | ファイルオープンエラー（CUSTBAL） | 残高ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E005 | ファイルオープンエラー（STKMST） | 銘柄マスタファイルのオープン失敗 | 致命的エラー | RC=12 |
| E006 | ファイルオープンエラー（JIKAMST） | 時価データファイルのオープン失敗 | 致命的エラー | RC=12 |
| E007 | ファイルオープンエラー（PLCUM） | 月次累計ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E008 | ファイルオープンエラー（PLCUMY） | 年次累計ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E009 | ファイルオープンエラー（PLREAL） | 実現損益結果ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E010 | ファイルオープンエラー（PLEVAL） | 評価損益結果ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E011 | ファイルオープンエラー（PLERR） | エラーファイルのオープン失敗 | 致命的エラー | RC=12 |
| E012 | ファイルオープンエラー（PLWARN） | 警告ファイルのオープン失敗 | 致命的エラー | RC=12 |
| E013 | ファイルオープンエラー（NBAT020L） | ログファイルのオープン失敗 | 致命的エラー | RC=12 |
| E014 | ファイルオープンエラー（YAKSWRK） | ソートワークファイルのオープン失敗 | 致命的エラー | RC=12 |
| E015 | 銘柄マスタ読込エラー | 銘柄マスタファイルの読込失敗 | 致命的エラー | RC=12 |
| E016 | 銘柄マスタ件数超過エラー | 銘柄マスタ件数が5,000件を超過 | 致命的エラー | RC=12 |
| E017 | 時価データ読込エラー | 時価データファイルの読込失敗 | 致命的エラー | RC=12 |
| E018 | 時価データ件数超過エラー | 時価データ件数が5,000件を超過 | 致命的エラー | RC=12 |
| E019 | 約定ファイル読込エラー | 約定ファイルの読込失敗 | 致命的エラー | RC=12 |
| E020 | ソートエラー | 売付約定ソート処理の失敗 | 致命的エラー | RC=12 |
| E021 | 集計ワーク読込エラー | 売付約定集計ワークファイルの読込失敗 | 致命的エラー | RC=12 |
| E022 | 売付集計ワーク読込エラー（マッチング） | マッチング処理中の売付集計ワーク読込失敗 | 致命的エラー | RC=12 |
| E023 | 残高ファイル読込エラー（マッチング） | マッチング処理中の残高ファイル読込失敗 | 致命的エラー | RC=12 |
| E024 | 実現損益結果書出しエラー | 実現損益計算結果ファイルへの書出し失敗 | 致命的エラー | RC=12 |
| E025 | 実現損益結果読込エラー（累計更新） | 累計更新処理中の実現損益結果読込失敗 | 致命的エラー | RC=12 |
| E026 | 月次累計 REWRITE エラー | 月次累計ファイルの REWRITE 失敗 | 致命的エラー | RC=12 |
| E027 | 月次累計 WRITE エラー | 月次累計ファイルへの新規 WRITE 失敗 | 致命的エラー | RC=12 |
| E028 | 月次累計 VSAM エラー | 月次累計ファイルのその他 VSAM エラー | 致命的エラー | RC=12 |
| E029 | 年次累計 REWRITE エラー | 年次累計ファイルの REWRITE 失敗 | 致命的エラー | RC=12 |
| E030 | 年次累計 WRITE エラー | 年次累計ファイルへの新規 WRITE 失敗 | 致命的エラー | RC=12 |
| E031 | 年次累計 VSAM エラー | 年次累計ファイルのその他 VSAM エラー | 致命的エラー | RC=12 |
| E032 | 残高ファイル再オープンエラー | 評価損益計算用の残高ファイル再オープン失敗 | 致命的エラー | RC=12 |
| E033 | 残高ファイル読込エラー（評価損益） | 評価損益計算処理中の残高ファイル読込失敗 | 致命的エラー | RC=12 |
| E034 | 評価損益結果書出しエラー | 評価損益計算結果ファイルへの書出し失敗 | 致命的エラー | RC=12 |
| E035 | 評価損益結果読込エラー（残高反映） | 残高反映処理中の評価損益結果読込失敗 | 致命的エラー | RC=12 |
| E036 | 残高ファイル更新エラー | 残高ファイルの評価損益反映 REWRITE 失敗 | 致命的エラー | RC=12 |
| E037 | 残高ファイル VSAM エラー | 残高ファイルのその他 VSAM エラー | 致命的エラー | RC=12 |
| E038 | 月次アーカイブ作成エラー | 月次損益確定アーカイブファイルの作成失敗 | 致命的エラー | RC=12 |
| E039 | 月次累計クリアエラー | 月次累計ファイルのゼロクリア失敗 | 致命的エラー | RC=12 |
| E040 | 年次アーカイブ作成エラー | 年次損益確定アーカイブファイルの作成失敗 | 致命的エラー | RC=12 |
| E041 | 年次累計クリアエラー | 年次累計ファイルのゼロクリア失敗 | 致命的エラー | RC=12 |
| E042 | フラグ設定エラー | 年間取引報告書生成フラグの書込み失敗 | 致命的エラー | RC=12 |

#### 7.1.2 データエラー（E200〜E299）

| エラーコード | エラー名称 | 発生条件 | 処理方式 | 復帰コード |
|-----------|---------|---------|---------|---------|
| E201 | 取得単価ゼロエラー | 残高ファイルの取得単価フィールドが0 | 継続エラー | RC=8 |
| E202 | 時価未取得警告 | 当日終値が取得できない（売買停止・ストップ等） | 警告 | RC=4 |
| E203 | 残高なし売付エラー | 売付約定に対応する残高レコードが存在しない | 継続エラー | RC=8 |
| E204 | 銘柄マスタ未登録警告 | 残高ファイルの銘柄コードが銘柄マスタに存在しない | 警告 | RC=4 |
| E205 | 残高ファイル不整合エラー | 評価損益結果に対応する残高レコードが存在しない | 継続エラー | RC=8 |

#### 7.1.3 DB2エラー（E300〜E399）

| エラーコード | エラー名称 | 発生条件 | 処理方式 | 復帰コード |
|-----------|---------|---------|---------|---------|
| E301 | DB2 アクセスエラー（営業日確認） | 営業日マスタ参照時の DB2 エラー | 致命的エラー | RC=12 |
| E302 | DB2 INSERT エラー（月次損益） | T_PL_MONTH テーブルへの INSERT 失敗 | 致命的エラー | RC=12 |
| E303 | DB2 INSERT エラー（年次損益） | T_PL_YEAR テーブルへの INSERT 失敗 | 致命的エラー | RC=12 |

#### 7.1.4 演算エラー（E900〜E999）

| エラーコード | エラー名称 | 発生条件 | 処理方式 | 復帰コード |
|-----------|---------|---------|---------|---------|
| E900 | 加重平均単価計算エラー | 売付加重平均単価計算時の桁あふれ | 異常終了 | RC=16 |
| E901 | 実現損益計算エラー | 実現損益金額計算時の桁あふれ | 異常終了 | RC=16 |
| E903 | 評価金額計算エラー | 評価金額計算時の桁あふれ | 異常終了 | RC=16 |
| E904 | 取得金額計算エラー | 取得金額計算時の桁あふれ | 異常終了 | RC=16 |

### 7.2 WTOメッセージ一覧

| メッセージID | 種別 | メッセージ文 | 出力タイミング |
|-----------|-----|-----------|------------|
| SECB020S | 情報 | NBAT020 START. DATE=YYYYMMDD | 処理開始時 |
| SECB020I | 情報 | NBAT020 NORMAL END. DATE=YYYYMMDD RC=0000 | 正常終了時 |
| SECB020W | 警告 | NBAT020 WARNING END. DATE=YYYYMMDD RC=0004 WARN=NNNNNN | 警告終了時 |
| SECB020E | エラー | NBAT020 ERROR END. DATE=YYYYMMDD RC=0008 ERR=NNNNNN | エラー終了時 |
| SECB020A | 異常 | NBAT020 ABEND. DATE=YYYYMMDD RC=0012 ERR=NNNNNN | 異常終了時 |
| SECB020M | 情報 | NBAT020 MONTH-END PROC COMPLETE. YYYYMM CNT=NNNNNN | 月次確定完了時 |
| SECB020Y | 情報 | NBAT020 YEAR-END PROC COMPLETE. YYYY CNT=NNNNNN | 年次確定完了時 |

---

## 第8章 復帰コード

| 復帰コード | 意味 | 発生条件 | 後続ジョブへの影響 |
|---------|-----|---------|---------------|
| RC=0 | 正常終了 | エラー件数=0、警告件数=0 | 後続ジョブ（NBAT040）を起動可 |
| RC=4 | 警告終了 | エラー件数=0、警告件数>0（E202・E204） | 後続ジョブ（NBAT040）を起動可 |
| RC=8 | エラー終了 | エラー件数1〜100件（E201・E203・E205） | 後続ジョブ（NBAT040）を起動可（要確認） |
| RC=12 | 異常終了 | 致命的エラー発生またはエラー件数>100件 | 後続ジョブ（NBAT040）を起動不可 |
| RC=16 | 重大異常終了 | 演算エラー（桁あふれ等）発生 | 後続ジョブ（NBAT040）を起動不可 |

---

## 付録A 関連ドキュメント一覧

| ドキュメントID | ドキュメント名 | 関連種別 |
|-------------|-------------|---------|
| SEC-BAT-RD-001 | 夜間バッチ処理 業務要件定義書 | 上位ドキュメント |
| SEC-BAT-SR-001 | 夜間バッチ処理 システム化要件定義書 | 上位ドキュメント |
| SEC-BAT-SD-001 | システム方式設計書 | 上位ドキュメント |
| SEC-BAT-FD-002 | 損益計算処理 機能設計書（第1分冊：概要・フロー） | 対応機能設計書 |
| SEC-BAT-FD-002-02 | 損益計算処理 機能設計書（第2分冊：実現損益計算詳細） | 対応機能設計書 |
| SEC-BAT-FD-002-03 | 損益計算処理 機能設計書（第3分冊：評価損益計算詳細） | 対応機能設計書 |
| SEC-BAT-FD-002-04 | 損益計算処理 機能設計書（第4分冊：エラー処理） | 対応機能設計書 |
| SEC-BAT-PD-001 | 残高更新処理 プログラム設計書 | 先行処理 |
| SEC-BAT-CD-002 | 損益計算処理 JCL設計書 | 関連設計書 |
| SEC-BAT-LD-001 | 約定ファイル ファイル設計書 | 入力ファイル |
| SEC-BAT-LD-002 | 顧客有価証券残高ファイル ファイル設計書 | 入出力ファイル |
| SEC-BAT-LD-003 | 損益計算結果ファイル ファイル設計書 | 出力ファイル |
| SEC-BAT-LD-007 | 銘柄マスタファイル ファイル設計書 | 入力ファイル |
| SEC-BAT-LD-009 | 夜間バッチパラメータファイル ファイル設計書 | 入力ファイル |
| SEC-BAT-LD-013 | 時価データファイル ファイル設計書 | 入力ファイル |
| SEC-BAT-LD-014 | 月次実現損益累計ファイル ファイル設計書 | 入出力ファイル |
| SEC-BAT-LD-015 | 年次実現損益累計ファイル ファイル設計書 | 入出力ファイル |

---

*以上*