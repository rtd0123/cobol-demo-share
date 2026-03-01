# 残高更新処理 プログラム設計書

| 項目 | 内容 |
|-----|------|
| ドキュメントID | SEC-BAT-PD-001 |
| ドキュメント名 | 残高更新処理 プログラム設計書 |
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
| プログラムID | SECB010 |
| プログラム名 | 残高更新処理 |
| 処理概要 | 毎営業日の夜間バッチにおいて、当日受渡分の約定データをもとに顧客の有価証券残高および現金残高を更新・確定させる処理。前日残高ファイル（CUSTBAL）を当日付に繰り越し、約定ファイル（YAKJIN）の当日受渡分を顧客コード・銘柄コード単位に集計して残高に加減算する。残高マイナスエラー（E201）発生時はエラーファイル（BALKERR）に書き出して処理を継続するが、エラー件数が100件を超えた場合は処理を中断する。現金残高不足（E203）は警告として記録し処理を継続する。 |
| 対応機能設計書 | SEC-BAT-FD-001（第1〜3分冊） |
| 対応ジョブID | NBAT010 |

---

## 第2章 入出力ファイル一覧

### 2.1 入力ファイル

| DDName | ファイル論理名 | レコード形式 | レコード長 | 処理種別 | 参照先 |
|-------|------------|-----------|---------|---------|-------|
| YAKJIN | 約定ファイル（当日受渡分） | FB | 200バイト | 入力 | SEC-BAT-LD-001 |
| CUSTBAL | 顧客有価証券残高ファイル（前日分） | FB | 160バイト | 入力 | SEC-BAT-LD-002 |
| CUSTCSH | 顧客現金残高ファイル（前日分） | FB | 120バイト | 入力 | SEC-BAT-LD-006 |
| STKMST | 銘柄マスタファイル | FB | 80バイト | 入力 | SEC-BAT-LD-007 |
| CUSTMST | 顧客マスタファイル | FB | 100バイト | 入力 | SEC-BAT-LD-008 |
| NBATPRM | 夜間バッチパラメータファイル | FB | 80バイト | 入力 | SEC-BAT-LD-009 |
| BALKWRK | 当日残高ワークファイル | FB | 160バイト | ワーク（入出力） | （本プログラム内部） |
| BALKWK2 | 残高更新用ワークファイル | FB | 100バイト | ワーク（入出力） | （本プログラム内部） |

### 2.2 出力ファイル

| DDName | ファイル論理名 | レコード形式 | レコード長 | 処理種別 | 参照先 |
|-------|------------|-----------|---------|---------|-------|
| CUSTBALO | 顧客有価証券残高ファイル（当日確定分） | FB | 160バイト | 出力 | SEC-BAT-LD-002 |
| CUSTCSHO | 顧客現金残高ファイル（当日確定分） | FB | 120バイト | 出力 | SEC-BAT-LD-006 |
| BALKERR | 残高更新エラーファイル | FB | 200バイト | 出力 | SEC-BAT-LD-010 |
| CSHWARN | 現金残高不足警告ファイル | FB | 100バイト | 出力 | SEC-BAT-LD-011 |
| NBAT010L | 処理結果ログファイル | FB | 133バイト | 出力 | SEC-BAT-LD-012 |

---

## 第3章 使用テーブル一覧

| テーブル名 | テーブル論理名 | 処理種別 | 参照先 |
|---------|------------|---------|-------|
| T_CUST_MST | 顧客マスタテーブル | SELECT | SEC-BAT-DD-001 |
| T_STK_MST | 銘柄マスタテーブル | SELECT | SEC-BAT-DD-002 |

---

## 第4章 プログラム構造

### 4.1 DIVISION構成

| DIVISION | 主な内容 |
|---------|---------|
| IDENTIFICATION DIVISION | プログラムID（SECB010）・作成日・作成者・処理概要コメント |
| ENVIRONMENT DIVISION | CONFIGURATION SECTION（IBM-370）、FILE-CONTROL（全ファイルのSELECT文・FILE STATUS指定） |
| DATA DIVISION | FILE SECTION（全ファイルのFD定義・レコード定義）、WORKING-STORAGE SECTION（定数・FILE STATUS変数・EOFフラグ・処理カウンタ・作業域・銘柄マスタテーブル） |
| PROCEDURE DIVISION | 0000-MAIN-PROCESSを起点とした構造化プログラム |

### 4.2 主要SECTION一覧

| SECTION名 | 処理概要 | 対応ステップ |
|---------|---------|-----------|
| 0000-MAIN-PROCESS | メイン処理（初期化〜終了の全体制御） | 全体 |
| 1000-INIT | 初期化処理（カウンタ・フラグのゼロクリア） | ステップ1 |
| 1100-READ-NBATPRM | パラメータファイル読込・営業日チェック | ステップ1 |
| 2000-OPEN-FILES | 全ファイルのオープン処理 | ステップ1 |
| 3000-LOAD-STK-MST | 銘柄マスタ全件読込・メモリテーブル展開 | ステップ2 |
| 4000-CARRY-FORWARD | 前日残高繰越処理（CUSTBAL→BALKWRK） | ステップ3 |
| 4100-READ-CUSTBAL | 前日残高ファイルREAD | ステップ3 |
| 4200-WRITE-BALKWRK | 当日残高ワークファイルWRITE | ステップ3 |
| 5000-COLLECT-YAKJIN | 約定データ取込・集計処理（YAKJIN→BALKWK2） | ステップ4 |
| 5100-READ-YAKJIN | 約定ファイルREAD | ステップ4 |
| 5200-WRITE-BALKWK2 | 残高更新用ワークファイルWRITE | ステップ4 |
| 5300-VALIDATE-YAKJIN | 約定データ妥当性チェック | ステップ4 |
| 6000-UPDATE-BALANCE | 有価証券残高更新処理（マッチング） | ステップ5 |
| 6100-READ-BALKWRK | 当日残高ワークファイルREAD | ステップ5 |
| 6200-READ-BALKWK2 | 残高更新用ワークファイルREAD | ステップ5 |
| 6300-MATCH-CASE1 | マッチングケース1（残高ワークのみ） | ステップ5 |
| 6400-MATCH-CASE2 | マッチングケース2（更新ワークのみ・新規買付） | ステップ5 |
| 6500-MATCH-CASE3 | マッチングケース3（両ファイル一致） | ステップ5 |
| 6600-CALC-UNIT-PRICE | 取得単価計算処理（総平均法） | ステップ5 |
| 6700-UPDATE-CASH | 現金残高更新処理 | ステップ6 |
| 7000-WRITE-CUSTBALO | 当日残高確定ファイルWRITE | ステップ5 |
| 7100-WRITE-BALKERR | 残高エラーファイルWRITE | ステップ5 |
| 7200-WRITE-CSHWARN | 現金残高不足警告ファイルWRITE | ステップ6 |
| 7900-WRITE-RESULT-LOG | 処理結果ログ出力 | ステップ7 |
| 8000-CLOSE-FILES | 全ファイルのクローズ処理 | ステップ8 |
| 9000-END-PROCESS | 終了処理（復帰コード設定・STOP RUN） | ステップ8 |
| 9100-DB-ERROR | DB2エラー処理（共通） | エラー処理 |
| 9200-FILE-ERROR | ファイルエラー処理（共通） | エラー処理 |
| 9500-WRITE-ERROR-LOG | エラーログ書出し処理 | エラー処理 |
| 9600-WTO-NOTIFY | WTOオペレータ通知処理 | エラー処理 |
| 9900-ABEND-PROCESS | 異常終了処理 | エラー処理 |

---

## 第5章 処理フロー

```
0000-MAIN-PROCESS:                         ※ FD-001 全体フロー
    PERFORM 1000-INIT
    PERFORM 1100-READ-NBATPRM
    IF 非営業日（WS-BIZDAY-FLG = '0'）
        PERFORM 9000-END-PROCESS（RC=0）
    END-IF
    PERFORM 2000-OPEN-FILES
    PERFORM 3000-LOAD-STK-MST
    PERFORM 4000-CARRY-FORWARD
        UNTIL CUSTBAL-EOF
    PERFORM 5000-COLLECT-YAKJIN
        UNTIL YAKJIN-EOF
    PERFORM 6000-UPDATE-BALANCE
        UNTIL BALKWRK-EOF AND BALKWK2-EOF
    PERFORM 6700-UPDATE-CASH
        UNTIL CUSTCSH-EOF
    PERFORM 7900-WRITE-RESULT-LOG
    IF 月末フラグ = '1'
        PERFORM 7950-MONTH-END-ARCHIVE
    END-IF
    PERFORM 8000-CLOSE-FILES
    PERFORM 9000-END-PROCESS
    STOP RUN.

1000-INIT:                                 ※ FD-001 ステップ1
    WS-NORMAL-CNT    = 0
    WS-ERROR-CNT     = 0
    WS-WARN-CNT      = 0
    WS-YAKJIN-CNT    = 0
    WS-DELIV-CNT     = 0
    WS-CUST-CNT      = 0
    WS-RETURN-CODE   = 0
    WS-COMMIT-CNT    = 0
    全EOFフラグ = 'N'
    EXIT.

1100-READ-NBATPRM:                         ※ FD-001 ステップ1
    OPEN INPUT NBATPRM
    IF WS-NBATPRM-STATUS NOT = '00'
        MOVE 'E001' TO WS-ERR-CODE
        PERFORM 9200-FILE-ERROR
    END-IF
    READ NBATPRM
    IF WS-NBATPRM-STATUS NOT = '00'
        MOVE 'E101' TO WS-ERR-CODE
        PERFORM 9200-FILE-ERROR
    END-IF
    WS-TODAY-DATE    = NBATPRM-PROC-DATE
    WS-PREV-DATE     = NBATPRM-PREV-DATE
    WS-BIZDAY-FLG    = NBATPRM-BIZDAY-FLG
    WS-MONTHEND-FLG  = NBATPRM-MONTHEND-FLG
    CLOSE NBATPRM
    EXIT.

2000-OPEN-FILES:                           ※ FD-001 ステップ1
    OPEN INPUT  YAKJIN
    IF WS-YAKJIN-STATUS NOT = '00'
        MOVE 'E001' TO WS-ERR-CODE
        PERFORM 9200-FILE-ERROR
    END-IF
    OPEN INPUT  CUSTBAL
    IF WS-CUSTBAL-STATUS NOT = '00'
        MOVE 'E002' TO WS-ERR-CODE
        PERFORM 9200-FILE-ERROR
    END-IF
    OPEN INPUT  CUSTCSH
    IF WS-CUSTCSH-STATUS NOT = '00'
        MOVE 'E003' TO WS-ERR-CODE
        PERFORM 9200-FILE-ERROR
    END-IF
    OPEN INPUT  STKMST
    IF WS-STKMST-STATUS NOT = '00'
        MOVE 'E004' TO WS-ERR-CODE
        PERFORM 9200-FILE-ERROR
    END-IF
    OPEN INPUT  CUSTMST
    IF WS-CUSTMST-STATUS NOT = '00'
        MOVE 'E005' TO WS-ERR-CODE
        PERFORM 9200-FILE-ERROR
    END-IF
    OPEN OUTPUT CUSTBALO
    OPEN OUTPUT CUSTCSHO
    OPEN OUTPUT BALKERR
    OPEN OUTPUT CSHWARN
    OPEN OUTPUT NBAT010L
    OPEN OUTPUT BALKWRK
    OPEN OUTPUT BALKWK2
    EXIT.

3000-LOAD-STK-MST:                         ※ FD-001 ステップ2
    WS-STK-TBL-CNT = 0
    PERFORM 3100-READ-STKMST
    PERFORM UNTIL STKMST-EOF
        WS-STK-TBL-CNT = WS-STK-TBL-CNT + 1
        IF WS-STK-TBL-CNT > DC-MAX-STK-CNT
            MOVE 'E102' TO WS-ERR-CODE
            PERFORM 9200-FILE-ERROR
        END-IF
        TB-STK-CODE(WS-STK-TBL-CNT)   = STKMST-STK-CODE
        TB-STK-NAME(WS-STK-TBL-CNT)   = STKMST-STK-NAME
        TB-STK-MARKET(WS-STK-TBL-CNT) = STKMST-MARKET-KBN
        TB-STK-UNIT(WS-STK-TBL-CNT)   = STKMST-UNIT-QTY
        TB-STK-STATUS(WS-STK-TBL-CNT) = STKMST-LIST-KBN
        PERFORM 3100-READ-STKMST
    END-PERFORM
    IF WS-STK-TBL-CNT = 0
        MOVE 'E006' TO WS-ERR-CODE
        PERFORM 9200-FILE-ERROR
    END-IF
    EXIT.

4000-CARRY-FORWARD:                        ※ FD-001 ステップ3
    MOVE CUSTBAL-RECORD TO BALKWRK-RECORD
    MOVE WS-TODAY-DATE  TO BALKWRK-BASE-DATE
    MOVE ZERO           TO BALKWRK-EVAL-PRICE
                           BALKWRK-EVAL-AMT
                           BALKWRK-EVAL-PL
    MOVE '0'            TO BALKWRK-EVAL-PL-KBN
    MOVE WS-TODAY-DATE  TO BALKWRK-UPD-DATE
    PERFORM 4200-WRITE-BALKWRK
    PERFORM 4100-READ-CUSTBAL
    EXIT.

5000-COLLECT-YAKJIN:                       ※ FD-001 ステップ4
    ADD 1 TO WS-YAKJIN-CNT
    IF YAKJIN-DELIV-DATE = WS-TODAY-DATE
    AND YAKJIN-TRADE-KBN = '1'
        PERFORM 5300-VALIDATE-YAKJIN
        IF WS-YAKJIN-VALID = 'Y'
            ADD 1 TO WS-DELIV-CNT
            PERFORM 5100-ACCUMULATE-YAKJIN
        END-IF
    END-IF
    PERFORM 5100-READ-YAKJIN
    EXIT.

5100-ACCUMULATE-YAKJIN:
    IF WS-PREV-CUST-CODE NOT = YAKJIN-CUST-CODE
    OR WS-PREV-STK-CODE  NOT = YAKJIN-STK-CODE
        IF WS-PREV-CUST-CODE NOT = SPACES
            PERFORM 5200-WRITE-BALKWK2
        END-IF
        MOVE YAKJIN-CUST-CODE TO WS-PREV-CUST-CODE
                                  BALKWK2-CUST-CODE
        MOVE YAKJIN-STK-CODE  TO WS-PREV-STK-CODE
                                  BALKWK2-STK-CODE
        MOVE ZERO TO WS-BUY-QTY
                     WS-SELL-QTY
                     WS-BUY-AMT
                     WS-SELL-AMT
    END-IF
    EVALUATE YAKJIN-BUYSELL-KBN
        WHEN '1'
            ADD YAKJIN-EXEC-QTY TO WS-BUY-QTY
            ADD YAKJIN-EXEC-AMT TO WS-BUY-AMT
        WHEN '2'
            ADD YAKJIN-EXEC-QTY TO WS-SELL-QTY
            ADD YAKJIN-EXEC-AMT TO WS-SELL-AMT
        WHEN OTHER
            MOVE 'E105' TO WS-ERR-CODE
            PERFORM 9200-FILE-ERROR
    END-EVALUATE
    EXIT.

6000-UPDATE-BALANCE:                       ※ FD-001 ステップ5
    EVALUATE TRUE
        WHEN BALKWRK-EOF AND BALKWK2-EOF
            CONTINUE
        WHEN BALKWK2-EOF
            PERFORM 6300-MATCH-CASE1
        WHEN BALKWRK-EOF
            PERFORM 6400-MATCH-CASE2
        WHEN BALKWRK-CUST-CODE < BALKWK2-CUST-CODE
            PERFORM 6300-MATCH-CASE1
        WHEN BALKWRK-CUST-CODE > BALKWK2-CUST-CODE
            PERFORM 6400-MATCH-CASE2
        WHEN BALKWRK-STK-CODE < BALKWK2-STK-CODE
            PERFORM 6300-MATCH-CASE1
        WHEN BALKWRK-STK-CODE > BALKWK2-STK-CODE
            PERFORM 6400-MATCH-CASE2
        WHEN OTHER
            PERFORM 6500-MATCH-CASE3
    END-EVALUATE
    EXIT.

6300-MATCH-CASE1:
    MOVE BALKWRK-RECORD TO CUSTBALO-RECORD
    PERFORM 7000-WRITE-CUSTBALO
    PERFORM 6100-READ-BALKWRK
    EXIT.

6400-MATCH-CASE2:
    INITIALIZE CUSTBALO-RECORD
    MOVE BALKWK2-CUST-CODE TO CUSTBALO-CUST-CODE
    MOVE BALKWK2-STK-CODE  TO CUSTBALO-STK-CODE
    MOVE WS-TODAY-DATE     TO CUSTBALO-BASE-DATE
    MOVE BALKWK2-BUY-QTY   TO CUSTBALO-HOLD-QTY
    MOVE BALKWK2-BUY-PRICE TO CUSTBALO-UNIT-PRICE
    MOVE BALKWK2-BUY-AMT   TO CUSTBALO-EXEC-AMT
    MOVE WS-TODAY-DATE     TO CUSTBALO-CREATE-DATE
                              CUSTBALO-UPD-DATE
    MOVE DC-PGM-ID         TO CUSTBALO-UPD-PGMID
    PERFORM 7000-WRITE-CUSTBALO
    PERFORM 6200-READ-BALKWK2
    EXIT.

6500-MATCH-CASE3:
    MOVE BALKWRK-RECORD TO CUSTBALO-RECORD
    IF BALKWK2-BUY-QTY > 0
        PERFORM 6600-CALC-UNIT-PRICE
    END-IF
    COMPUTE WS-HOLD-QTY =
        BALKWRK-HOLD-QTY + BALKWK2-BUY-QTY - BALKWK2-SELL-QTY
    EVALUATE TRUE
        WHEN WS-HOLD-QTY > 0
            MOVE WS-HOLD-QTY TO CUSTBALO-HOLD-QTY
            COMPUTE CUSTBALO-EXEC-AMT =
                WS-NEW-UNIT-PRICE * WS-HOLD-QTY
            PERFORM 7000-WRITE-CUSTBALO
        WHEN WS-HOLD-QTY = 0
            MOVE ZERO TO CUSTBALO-HOLD-QTY
                         CUSTBALO-EXEC-AMT
            PERFORM 7000-WRITE-CUSTBALO
        WHEN WS-HOLD-QTY < 0
            MOVE 'E201' TO WS-ERR-CODE
            PERFORM 7100-WRITE-BALKERR
            ADD 1 TO WS-ERROR-CNT
            IF WS-ERROR-CNT > DC-MAX-ERROR-CNT
                MOVE 'E202' TO WS-ERR-CODE
                PERFORM 9200-FILE-ERROR
            END-IF
    END-EVALUATE
    PERFORM 6100-READ-BALKWRK
    PERFORM 6200-READ-BALKWK2
    EXIT.

6600-CALC-UNIT-PRICE:                      ※ FD-001 ステップ5 取得単価計算（総平均法）
    IF BALKWRK-HOLD-QTY = 0
        MOVE BALKWK2-BUY-PRICE TO WS-NEW-UNIT-PRICE
    ELSE
        COMPUTE WS-NEW-UNIT-PRICE ROUNDED =
            (BALKWRK-EXEC-AMT + BALKWK2-BUY-AMT) /
            (BALKWRK-HOLD-QTY + BALKWK2-BUY-QTY)
            ON SIZE ERROR
                MOVE 'E901' TO WS-ERR-CODE
                MOVE 'SIZE ERROR IN UNIT-PRICE CALC' TO WS-ERR-TEXT
                PERFORM 9900-ABEND-PROCESS
        END-COMPUTE
    END-IF
    MOVE WS-NEW-UNIT-PRICE TO CUSTBALO-UNIT-PRICE
    EXIT.

6700-UPDATE-CASH:                          ※ FD-001 ステップ6
    MOVE CUSTCSH-RECORD TO CUSTCSHO-RECORD
    MOVE WS-TODAY-DATE  TO CUSTCSHO-BASE-DATE
    PERFORM 6710-CALC-CASH-UPDATE
    EVALUATE TRUE
        WHEN WS-NEW-CASH-BAL >= 0
            MOVE WS-NEW-CASH-BAL TO CUSTCSHO-CASH-BAL
            PERFORM 7300-WRITE-CUSTCSHO
        WHEN OTHER
            MOVE WS-NEW-CASH-BAL TO CUSTCSHO-CASH-BAL
            MOVE 'E203' TO WS-ERR-CODE
            PERFORM 7200-WRITE-CSHWARN
            ADD 1 TO WS-WARN-CNT
            PERFORM 7300-WRITE-CUSTCSHO
    END-EVALUATE
    PERFORM 6800-READ-CUSTCSH
    EXIT.

6710-CALC-CASH-UPDATE:
    MOVE ZERO TO WS-SELL-DELIV-AMT
                 WS-BUY-DELIV-AMT
    PERFORM 6720-SEARCH-BALKWK2-BY-CUST
    COMPUTE WS-NEW-CASH-BAL =
        CUSTCSH-CASH-BAL
        + WS-SELL-DELIV-AMT
        - WS-BUY-DELIV-AMT
        ON SIZE ERROR
            MOVE 'E902' TO WS-ERR-CODE
            MOVE 'SIZE ERROR IN CASH-BAL CALC' TO WS-ERR-TEXT
            PERFORM 9900-ABEND-PROCESS
    END-COMPUTE
    EXIT.

7900-WRITE-RESULT-LOG:                     ※ FD-001 ステップ7
    MOVE WS-TODAY-DATE   TO NBAT010L-PROC-DATE
    MOVE WS-START-TIME   TO NBAT010L-START-TIME
    MOVE FUNCTION CURRENT-DATE(9:6) TO NBAT010L-END-TIME
    MOVE WS-YAKJIN-CNT   TO NBAT010L-YAKJIN-CNT
    MOVE WS-DELIV-CNT    TO NBAT010L-DELIV-CNT
    MOVE WS-CUST-CNT     TO NBAT010L-CUST-CNT
    MOVE WS-NORMAL-CNT   TO NBAT010L-NORMAL-CNT
    MOVE WS-ERROR-CNT    TO NBAT010L-ERROR-CNT
    MOVE WS-WARN-CNT     TO NBAT010L-WARN-CNT
    WRITE NBAT010L-RECORD
    EXIT.

8000-CLOSE-FILES:                          ※ FD-001 ステップ8
    CLOSE YAKJIN
    CLOSE CUSTBAL
    CLOSE CUSTCSH
    CLOSE STKMST
    CLOSE CUSTMST
    CLOSE CUSTBALO
    CLOSE CUSTCSHO
    CLOSE BALKERR
    CLOSE CSHWARN
    CLOSE NBAT010L
    CLOSE BALKWRK
    CLOSE BALKWK2
    EXIT.

9000-END-PROCESS:
    EVALUATE TRUE
        WHEN WS-ERROR-CNT > 0
            MOVE 8 TO WS-RETURN-CODE
        WHEN WS-WARN-CNT > 0
            MOVE 4 TO WS-RETURN-CODE
        WHEN OTHER
            MOVE 0 TO WS-RETURN-CODE
    END-EVALUATE
    MOVE WS-RETURN-CODE TO RETURN-CODE
    STOP RUN
    EXIT.
```

---

## 第6章 主要処理ロジック

### 6.1 取得単価計算（総平均法）

買付がある場合、以下の計算式で取得単価を再計算する。

```
【新規買付（前日残高ゼロ）の場合】
  新取得単価 ＝ 買付加重平均単価

【既存保有銘柄に買付がある場合】
  新取得金額 ＝ 既存取得金額 ＋ 買付代金合計
  新保有数量（買付後） ＝ 前日残高 ＋ 買付数量合計
  新取得単価 ＝ 新取得金額 ÷ 新保有数量（買付後）
               （ROUNDED：小数点以下四捨五入）
               （ON SIZE ERROR → E901 → RC=12 処理中断）
```

### 6.2 有価証券残高更新（マッチング処理）

BALKWRK（当日残高ワーク）とBALKWK2（残高更新用ワーク）を顧客コード・銘柄コード順に同時読み込みし、以下のケース判定を行う。

| ケース | 条件 | 処理 |
|-------|-----|-----|
| ケース1 | BALKWRK のみ存在（当日約定なし） | 前日残高をそのまま CUSTBALO へ書き出す |
| ケース2 | BALKWK2 のみ存在（新規買付） | 前日残高ゼロとして買付数量を CUSTBALO へ書き出す |
| ケース3 | 両ファイル一致（既存銘柄の売買） | 取得単価再計算後、更新後残高を判定して書き出す |

### 6.3 現金残高更新計算

```
売付受渡金額合計 ＝ 売付代金合計 － 売付手数料合計 － 売付消費税合計
買付受渡金額合計 ＝ 買付代金合計 ＋ 買付手数料合計 ＋ 買付消費税合計
更新後現金残高   ＝ 前日繰越現金残高 ＋ 売付受渡金額合計 － 買付受渡金額合計
                   （ON SIZE ERROR → E902 → RC=12 処理中断）
```

※ 本ステップ実行時点では手数料計算処理（NBAT030）は未実行のため、手数料・消費税は概算値（手数料マスタの最高料率）を使用する。

### 6.4 エラー件数超過チェック

```
IF WS-ERROR-CNT > DC-MAX-ERROR-CNT（100件）
    MOVE 'E202' TO WS-ERR-CODE
    MOVE 'ERROR COUNT EXCEEDED 100' TO WS-ERR-TEXT
    PERFORM 9200-FILE-ERROR  → RC=12 処理中断
END-IF
```

---

## 第7章 エラー処理

| エラーコード | エラー内容 | 検出条件 | 処理内容 | 復帰コード |
|-----------|---------|---------|---------|---------|
| E001 | 約定ファイルオープンエラー | WS-YAKJIN-STATUS ≠ '00' | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E002 | 前日残高ファイルオープンエラー | WS-CUSTBAL-STATUS ≠ '00' | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E003 | 現金残高ファイルオープンエラー | WS-CUSTCSH-STATUS ≠ '00' | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E004 | 銘柄マスタファイルオープンエラー | WS-STKMST-STATUS ≠ '00' | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E005 | 顧客マスタファイルオープンエラー | WS-CUSTMST-STATUS ≠ '00' | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E006 | 銘柄マスタ件数ゼロエラー | WS-STK-TBL-CNT = 0 | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E007 | 前日残高ファイル読込エラー | WS-CUSTBAL-STATUS ≠ '00' かつ ≠ '10' | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E008 | 約定ファイル読込エラー | WS-YAKJIN-STATUS ≠ '00' かつ ≠ '10' | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E101 | パラメータファイル読込エラー | WS-NBATPRM-STATUS ≠ '00' | エラーログ出力・WTO通知・処理中断 | RC=12 |
| E102 | 銘柄マスタ件数超過エラー | WS-STK-TBL-CNT > 5000 | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E103 | 顧客コード不存在エラー | 顧客コードが T_CUST_MST に存在しない | 当該約定をスキップ・エラーカウンタ+1・処理継続 | RC=8（エラー件数>0の場合） |
| E104 | 銘柄コード不存在エラー | 銘柄コードが銘柄マスタテーブルに存在しない | 当該約定をスキップ・エラーカウンタ+1・処理継続 | RC=8（エラー件数>0の場合） |
| E105 | 売買区分不正エラー | YAKJIN-BUYSELL-KBN ≠ '1' かつ ≠ '2' | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E201 | 売超過エラー | 更新後残高 ＜ 0 | エラーファイル（BALKERR）へ書き出し・エラーカウンタ+1・処理継続 | RC=8（エラー件数>0の場合） |
| E202 | エラー件数超過エラー | WS-ERROR-CNT > 100 | エラーログ出力・WTO通知・全ファイルCLOSE・処理中断 | RC=12 |
| E203 | 現金残高不足警告 | 更新後現金残高 ＜ 0 | 警告ファイル（CSHWARN）へ書き出し・警告カウンタ+1・処理継続 | RC=4（エラーなし・警告あり） |
| E300 | DB2 SQLエラー | SQLCODE ＜ 0 | SQLCODEをエラーログに出力・ROLLBACK・処理中断 | RC=12 |
| E901 | 取得単価計算桁あふれ | COMPUTE ON SIZE ERROR | エラーログ出力・WTO通知・処理中断 | RC=12 |
| E902 | 現金残高計算桁あふれ | COMPUTE ON SIZE ERROR | エラーログ出力・WTO通知・処理中断 | RC=12 |

---

## 第8章 復帰コード

| 復帰コード | 条件 | 意味 |
|----------|-----|-----|
| 0 | エラー件数＝0 かつ 警告件数＝0 | 正常終了 |
| 4 | エラー件数＝0 かつ 警告件数＞0（現金残高不足警告のみ） | 警告終了 |
| 8 | エラー件数＞0（売超過エラー・データエラー） | エラー終了 |
| 12 | 致命的エラー（ファイルI/Oエラー・桁あふれ・エラー件数超過等） | 異常終了 |

---

## 付録A 関連ドキュメント

| ドキュメントID | ドキュメント名 | 関連種別 |
|-------------|-------------|---------|
| SEC-BAT-FD-001 | 残高更新処理 機能設計書（第1分冊） | 上位ドキュメント |
| SEC-BAT-FD-001-02 | 残高更新処理 機能設計書（第2分冊：処理詳細） | 上位ドキュメント |
| SEC-BAT-FD-001-03 | 残高更新処理 機能設計書（第3分冊：エラー処理） | 上位ドキュメント |
| SEC-BAT-LD-001 | 約定ファイル ファイル設計書 | 入力ファイル定義 |
| SEC-BAT-LD-002 | 顧客有価証券残高ファイル ファイル設計書 | 入出力ファイル定義 |
| SEC-BAT-CD-001 | 残高更新処理 JCL設計書 | 下位ドキュメント |
| DOC-RULE-CB-v1.0 | COBOLコーディング規約書 | コーディング規約 |

---

*以上*