# 手数料計算処理 プログラム設計書

| 項目 | 内容 |
|-----|------|
| ドキュメントID | SEC-BAT-PD-003 |
| ドキュメント名 | 手数料計算処理 プログラム設計書 |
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
| プログラムID | SECB030 |
| プログラム名 | 手数料計算処理 |
| 処理概要 | 毎営業日の夜間バッチにおいて、残高更新処理（NBAT010）の正常終了後に損益計算処理（NBAT020）と並列起動され、当日受渡分の約定に対する売買手数料・消費税を計算する処理。約定金額に応じた大蔵省令手数料率テーブル（9区分）を適用して手数料額を算出し、消費税率3%を加算する。手数料の最低額は1,000円。計算結果は手数料計算結果ファイル（COMREAL）へ出力し、顧客コード単位に集計した結果を顧客別手数料集計ファイル（COMAGG）へ出力する。約定金額ゼロ（E201）・マイナス（E202）・手数料率区分未定義（E203）はエラーファイルに書き出して処理継続。エラー件数が100件を超えた場合は処理中断（RC=12）。 |
| 対応機能設計書 | SEC-BAT-FD-003（第1〜2分冊） |
| 対応ジョブID | NBAT030 |

---

## 第2章 入出力ファイル一覧

### 2.1 入力ファイル

| DDName | ファイル論理名 | レコード形式 | レコード長 | 処理種別 | 参照先 |
|-------|------------|-----------|---------|---------|-------|
| YAKJIN | 約定ファイル（当日受渡分） | FB | 200バイト | 入力 | SEC-BAT-LD-001 |
| COMMST | 手数料率マスタファイル | FB | 50バイト | 入力 | SEC-BAT-LD-020 |
| NBATPRM | 夜間バッチパラメータファイル | FB | 80バイト | 入力 | SEC-BAT-LD-009 |

### 2.2 出力ファイル

| DDName | ファイル論理名 | レコード形式 | レコード長 | 処理種別 | 参照先 |
|-------|------------|-----------|---------|---------|-------|
| COMREAL | 手数料計算結果ファイル | FB | 160バイト | 出力 | SEC-BAT-LD-004 |
| COMAGG | 顧客別手数料集計ファイル | FB | 100バイト | 出力 | SEC-BAT-LD-021 |
| COMERR | 手数料計算エラーファイル | FB | 140バイト | 出力 | SEC-BAT-LD-022 |
| NBAT030L | 処理結果ログファイル | FB | 133バイト | 出力 | SEC-BAT-LD-023 |

### 2.3 ワークファイル

| DDName | ファイル論理名 | レコード形式 | レコード長 | 用途 |
|-------|------------|-----------|---------|-----|
| COMSWRK | 手数料計算結果ソートワークファイル | FB | 160バイト | 顧客コード・約定番号順ソート用一時ファイル |

---

## 第3章 使用テーブル（DB2）

| テーブル名 | 論理名 | アクセス種別 | 用途 |
|---------|-------|-----------|-----|
| T_BIZDAY | 営業日マスタテーブル | SELECT | 処理日付の営業日確認 |

---

## 第4章 プログラム構造

### 4.1 DIVISION構成

| DIVISION | 主な内容 |
|---------|---------|
| IDENTIFICATION DIVISION | プログラムID（SECB030）・作成日・作成者 |
| ENVIRONMENT DIVISION | ファイル割り当て（SELECT文）：YAKJIN・COMMST・NBATPRM・COMREAL・COMAGG・COMERR・NBAT030L・COMSWRK |
| DATA DIVISION | FD定義（全8ファイル）・WORKING-STORAGE SECTION（定数・作業域・手数料率テーブル・DB2 SQLCA・ホスト変数） |
| PROCEDURE DIVISION | SECTIONベース構成（0000-MAIN-PROCESS〜9900-ABEND-PROCESS） |

### 4.2 主要SECTION一覧

| SECTION名 | 処理概要 | 対応FDステップ |
|---------|---------|------------|
| 0000-MAIN-PROCESS | メイン処理（全体制御・6フェーズ） | FD-003 全体フロー |
| 1000-INIT-PROCESS | 初期化処理（カウンタ・フラグ初期化） | FD-003 ステップ1 |
| 1100-READ-NBATPRM | パラメータファイル読込・DB2営業日確認 | FD-003 ステップ1 |
| 2000-OPEN-FILES | 全ファイルオープン | FD-003 ステップ1 |
| 3000-LOAD-COM-TBL | 手数料率テーブル読込・メモリ展開 | FD-003 ステップ2 |
| 4000-CALC-COMMISSION | 約定データ読込・手数料計算メインループ | FD-003 ステップ3 |
| 4100-JUDGE-COM-RATE | 手数料率区分判定 | FD-003 ステップ3(2) |
| 4200-COMPUTE-COM | 手数料額・消費税額・合計額計算 | FD-003 ステップ3(3) |
| 4300-WRITE-COMSWRK | 手数料計算結果ワークファイル書出し | FD-003 ステップ3(4) |
| 5000-SORT-COMREAL | 手数料計算結果ファイルソート | FD-003 ステップ3(5) |
| 6000-AGG-BY-CUST | 顧客別手数料集計（グループブレーク） | FD-003 ステップ4 |
| 6100-WRITE-COMAGG | 顧客別集計結果書出し | FD-003 ステップ4 |
| 9000-WRITE-RESULT-LOG | 処理結果ログ出力・コンソールWTO | FD-003 ステップ5 |
| 9100-CLOSE-FILES | 全ファイルクローズ | FD-003 ステップ6 |
| 9200-END-PROCESS | 復帰コード設定・STOP RUN | FD-003 ステップ6 |
| 9300-DB-ERROR | DB2エラー処理（ログ出力・処理中断） | FD-003 第5章 |
| 9400-FILE-ERROR | ファイルエラー処理（ログ出力・処理中断） | FD-003 第5章 |
| 9900-ABEND-PROCESS | 重大異常終了処理（RC=16） | FD-003 第5章 |

---

## 第5章 処理フロー

```
0000-MAIN-PROCESS:
    PERFORM 1000-INIT-PROCESS
    PERFORM 1100-READ-NBATPRM
    PERFORM 2000-OPEN-FILES
    PERFORM 3000-LOAD-COM-TBL
    PERFORM 4000-CALC-COMMISSION
    PERFORM 5000-SORT-COMREAL
    PERFORM 6000-AGG-BY-CUST
    PERFORM 9000-WRITE-RESULT-LOG
    PERFORM 9100-CLOSE-FILES
    PERFORM 9200-END-PROCESS

1000-INIT-PROCESS:
    MOVE 0      TO WS-CNT-YAKJ-IN WS-CNT-COM-OUT WS-CNT-AGG-OUT
                   WS-CNT-ERR WS-AMT-YAKJ-TOTAL
                   WS-AMT-COM-TOTAL WS-AMT-TAX-TOTAL WS-COM-TBL-CNT
    MOVE 'N'    TO WS-YAKJIN-EOF WS-COMREAL-EOF WS-COMMST-EOF

1100-READ-NBATPRM:
    OPEN INPUT NBATPRM
    READ NBATPRM
        MOVE NBATPRM-PROC-DATE     TO WS-PROC-DATE
        MOVE NBATPRM-MONTH-END-FLG TO WS-MONTH-END
        MOVE NBATPRM-YEAR-END-FLG  TO WS-YEAR-END
    CLOSE NBATPRM
    IF WS-PROC-DATE 形式不正
        PERFORM 9400-FILE-ERROR（E001）
        PERFORM 9200-END-PROCESS（RC=12）
    END-IF
    EXEC SQL
        SELECT BIZDAY_FLG INTO :HV-BIZDAY-FLG
        FROM T_BIZDAY WHERE BIZDAY_DATE = :HV-PROC-DATE
    END-EXEC
    IF SQLCODE = +100
        PERFORM 9300-DB-ERROR（E002 非営業日）→ RC=12
    END-IF
    IF SQLCODE < 0
        PERFORM 9300-DB-ERROR（E301 DB2エラー）→ RC=12
    END-IF

2000-OPEN-FILES:
    OPEN INPUT  YAKJIN  → STATUS ≠ '00': E003 → RC=12
    OPEN INPUT  COMMST  → STATUS ≠ '00': E004 → RC=12
    OPEN OUTPUT COMSWRK → STATUS ≠ '00': E008 → RC=12
    OPEN OUTPUT COMERR  → STATUS ≠ '00': E007 → RC=12
    OPEN OUTPUT NBAT030L → STATUS ≠ '00': E008 → RC=12

3000-LOAD-COM-TBL:
    PERFORM UNTIL WS-COMMST-EOF = 'Y'
        READ COMMST
            AT END SET WS-COMMST-EOF TO TRUE
            NOT AT END
                ADD 1 TO WS-COM-TBL-CNT
                IF WS-COM-TBL-CNT > 9
                    PERFORM 9400-FILE-ERROR（E010）→ RC=12
                END-IF
                MOVE COMMST-COM-KBN   TO WS-COM-KBN(WS-COM-TBL-CNT)
                MOVE COMMST-AMT-FROM  TO WS-COM-AMT-FROM(WS-COM-TBL-CNT)
                MOVE COMMST-AMT-TO    TO WS-COM-AMT-TO(WS-COM-TBL-CNT)
                MOVE COMMST-COM-RATE  TO WS-COM-RATE(WS-COM-TBL-CNT)
                MOVE COMMST-COM-FIXED TO WS-COM-FIXED(WS-COM-TBL-CNT)
                MOVE COMMST-COM-MIN   TO WS-COM-MIN(WS-COM-TBL-CNT)
        END-READ
    END-PERFORM
    IF WS-COM-TBL-CNT = 0
        PERFORM 9400-FILE-ERROR（E011）→ RC=12
    END-IF

4000-CALC-COMMISSION:
    PERFORM UNTIL WS-YAKJIN-EOF = 'Y'
        READ YAKJIN
            AT END SET WS-YAKJIN-EOF TO TRUE
            NOT AT END
                ADD 1 TO WS-CNT-YAKJ-IN
                IF YAKJIN-UKEWATASHI-DATE ≠ WS-PROC-DATE
                    CONTINUE
                END-IF
                IF YAKJIN-STATUS ≠ '1'
                    CONTINUE
                END-IF
                IF YAKJIN-COM-CALC-FLG ≠ '0'
                    CONTINUE
                END-IF
                IF YAKJIN-TORIHIKI-KBN ≠ '1'
                    CONTINUE
                END-IF
                IF YAKJIN-YAKJ-AMT = 0
                    PERFORM 9400-FILE-ERROR（E201・継続）
                    ADD 1 TO WS-CNT-ERR
                    IF WS-CNT-ERR > 100
                        PERFORM 9200-END-PROCESS（RC=12）
                    END-IF
                    CONTINUE
                END-IF
                IF YAKJIN-YAKJ-AMT < 0
                    PERFORM 9400-FILE-ERROR（E202・継続）
                    ADD 1 TO WS-CNT-ERR
                    IF WS-CNT-ERR > 100
                        PERFORM 9200-END-PROCESS（RC=12）
                    END-IF
                    CONTINUE
                END-IF
                PERFORM 4100-JUDGE-COM-RATE
                IF WS-COM-RATE-FOUND = 'N'
                    CONTINUE
                END-IF
                PERFORM 4200-COMPUTE-COM
                PERFORM 4300-WRITE-COMSWRK
        END-READ
    END-PERFORM

4100-JUDGE-COM-RATE:
    MOVE 'N' TO WS-COM-RATE-FOUND
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > WS-COM-TBL-CNT
        IF WS-COM-AMT-FROM(I) <= YAKJIN-YAKJ-AMT
           AND YAKJIN-YAKJ-AMT <= WS-COM-AMT-TO(I)
            MOVE WS-COM-KBN(I)   TO WS-COM-KBN-WORK
            MOVE WS-COM-RATE(I)  TO WS-COM-RATE-WORK
            MOVE WS-COM-FIXED(I) TO WS-COM-FIXED-WORK
            MOVE WS-COM-MIN(I)   TO WS-COM-MIN-WORK
            MOVE 'Y'             TO WS-COM-RATE-FOUND
        END-IF
    END-PERFORM
    IF WS-COM-RATE-FOUND = 'N'
        PERFORM 9400-FILE-ERROR（E203・継続）
        ADD 1 TO WS-CNT-ERR
        IF WS-CNT-ERR > 100
            PERFORM 9200-END-PROCESS（RC=12）
        END-IF
    END-IF

4200-COMPUTE-COM:
    COMPUTE WS-COM-AMT-WORK =
        YAKJIN-YAKJ-AMT * WS-COM-RATE-WORK / 10000
        ON SIZE ERROR PERFORM 9900-ABEND-PROCESS
    END-COMPUTE
    COMPUTE WS-COM-AMT =
        FUNCTION INTEGER(WS-COM-AMT-WORK) + WS-COM-FIXED-WORK
        ON SIZE ERROR PERFORM 9900-ABEND-PROCESS
    END-COMPUTE
    IF WS-COM-AMT < WS-COM-MIN-WORK
        MOVE WS-COM-MIN-WORK TO WS-COM-AMT
        MOVE '1' TO WS-MIN-COM-FLG
    ELSE
        MOVE '0' TO WS-MIN-COM-FLG
    END-IF
    COMPUTE WS-TAX-AMT-WORK = WS-COM-AMT * 3 / 100
        ON SIZE ERROR PERFORM 9900-ABEND-PROCESS
    END-COMPUTE
    COMPUTE WS-TAX-AMT = FUNCTION INTEGER(WS-TAX-AMT-WORK)
        ON SIZE ERROR PERFORM 9900-ABEND-PROCESS
    END-COMPUTE
    COMPUTE WS-COM-TOTAL = WS-COM-AMT + WS-TAX-AMT
        ON SIZE ERROR PERFORM 9900-ABEND-PROCESS
    END-COMPUTE
    EVALUATE YAKJIN-BAIBAI-KBN
        WHEN '1'
            COMPUTE WS-UKEWATASHI-AMT = YAKJIN-YAKJ-AMT + WS-COM-TOTAL
        WHEN '2'
            COMPUTE WS-UKEWATASHI-AMT = YAKJIN-YAKJ-AMT - WS-COM-TOTAL
    END-EVALUATE
    ADD YAKJIN-YAKJ-AMT TO WS-AMT-YAKJ-TOTAL
    ADD WS-COM-AMT      TO WS-AMT-COM-TOTAL
    ADD WS-TAX-AMT      TO WS-AMT-TAX-TOTAL

4300-WRITE-COMSWRK:
    MOVE WS-PROC-DATE        TO COMSWRK-PROC-DATE
    MOVE YAKJIN-CUST-CODE    TO COMSWRK-CUST-CODE
    MOVE YAKJIN-YAKJ-NO      TO COMSWRK-YAKJ-NO
    MOVE YAKJIN-YAKJ-DATE    TO COMSWRK-YAKJ-DATE
    MOVE YAKJIN-STK-CODE     TO COMSWRK-STK-CODE
    MOVE YAKJIN-BAIBAI-KBN   TO COMSWRK-BAIBAI-KBN
    MOVE YAKJIN-TORIHIKI-KBN TO COMSWRK-TORIHIKI-KBN
    MOVE YAKJIN-YAKJ-AMT     TO COMSWRK-YAKJ-AMT
    MOVE WS-COM-KBN-WORK     TO COMSWRK-COM-KBN
    MOVE WS-COM-RATE-WORK    TO COMSWRK-COM-RATE
    MOVE WS-COM-FIXED-WORK   TO COMSWRK-COM-FIXED
    MOVE WS-COM-AMT          TO COMSWRK-COM-AMT
    MOVE WS-MIN-COM-FLG      TO COMSWRK-MIN-COM-FLG
    MOVE WS-TAX-AMT          TO COMSWRK-TAX-AMT
    MOVE WS-COM-TOTAL        TO COMSWRK-COM-TOTAL
    MOVE WS-UKEWATASHI-AMT   TO COMSWRK-UKEWATASHI-AMT
    MOVE YAKJIN-KOZA-KBN     TO COMSWRK-KOZA-KBN
    MOVE 'SECB030'           TO COMSWRK-PGM-ID
    WRITE COMSWRK-RECORD
        → STATUS ≠ '00': E013 → RC=12
    ADD 1 TO WS-CNT-COM-OUT

5000-SORT-COMREAL:
    CLOSE COMSWRK
    SORT COMSWRK ON ASCENDING KEY
        COMSWRK-CUST-CODE COMSWRK-YAKJ-NO
    GIVING COMREAL
    IF SORT-RETURN ≠ 0
        PERFORM 9400-FILE-ERROR（E014）→ RC=12
    END-IF
    OPEN INPUT COMREAL

6000-AGG-BY-CUST:
    OPEN OUTPUT COMAGG
    MOVE SPACES TO WS-PREV-CUST-CODE
    MOVE 0 TO WS-AGG-YAKJ-CNT WS-AGG-YAKJ-AMT
              WS-AGG-COM-AMT  WS-AGG-TAX-AMT WS-AGG-COM-TOTAL
    PERFORM UNTIL WS-COMREAL-EOF = 'Y'
        READ COMREAL
            AT END
                SET WS-COMREAL-EOF TO TRUE
                IF WS-PREV-CUST-CODE ≠ SPACES
                    PERFORM 6100-WRITE-COMAGG
                END-IF
            NOT AT END
                IF COMREAL-CUST-CODE ≠ WS-PREV-CUST-CODE
                   AND WS-PREV-CUST-CODE ≠ SPACES
                    PERFORM 6100-WRITE-COMAGG
                    MOVE 0 TO WS-AGG-YAKJ-CNT WS-AGG-YAKJ-AMT
                              WS-AGG-COM-AMT  WS-AGG-TAX-AMT
                              WS-AGG-COM-TOTAL
                END-IF
                ADD 1                 TO WS-AGG-YAKJ-CNT
                ADD COMREAL-YAKJ-AMT  TO WS-AGG-YAKJ-AMT
                ADD COMREAL-COM-AMT   TO WS-AGG-COM-AMT
                ADD COMREAL-TAX-AMT   TO WS-AGG-TAX-AMT
                ADD COMREAL-COM-TOTAL TO WS-AGG-COM-TOTAL
                MOVE COMREAL-CUST-CODE TO WS-PREV-CUST-CODE
        END-READ
    END-PERFORM

6100-WRITE-COMAGG:
    MOVE WS-PROC-DATE        TO COMAGG-PROC-DATE
    MOVE WS-PREV-CUST-CODE   TO COMAGG-CUST-CODE
    MOVE WS-AGG-YAKJ-CNT     TO COMAGG-YAKJ-CNT
    MOVE WS-AGG-YAKJ-AMT     TO COMAGG-YAKJ-AMT
    MOVE WS-AGG-COM-AMT      TO COMAGG-COM-AMT
    MOVE WS-AGG-TAX-AMT      TO COMAGG-TAX-AMT
    MOVE WS-AGG-COM-TOTAL    TO COMAGG-COM-TOTAL
    WRITE COMAGG-RECORD
        → STATUS ≠ '00': E016 → RC=12
    ADD 1 TO WS-CNT-AGG-OUT

9000-WRITE-RESULT-LOG:
    NBAT030L へ処理結果を出力する
        処理日付・処理開始/終了時刻
        約定ファイル読込件数：WS-CNT-YAKJ-IN
        手数料計算結果出力件数：WS-CNT-COM-OUT
        顧客別集計結果出力件数：WS-CNT-AGG-OUT
        約定金額合計：WS-AMT-YAKJ-TOTAL
        手数料額合計：WS-AMT-COM-TOTAL
        消費税額合計：WS-AMT-TAX-TOTAL
        エラー件数：WS-CNT-ERR
    DISPLAY WTOメッセージ UPON CONSOLE

9100-CLOSE-FILES:
    CLOSE COMREAL COMAGG COMERR NBAT030L

9200-END-PROCESS:
    EVALUATE TRUE
        WHEN WS-CNT-ERR = 0
            MOVE 0  TO RETURN-CODE
        WHEN WS-CNT-ERR > 0 AND WS-CNT-ERR <= 100
            MOVE 8  TO RETURN-CODE
        WHEN WS-CNT-ERR > 100
            MOVE 12 TO RETURN-CODE
    END-EVALUATE
    STOP RUN

---

## 第6章 主要処理ロジック

### 6.1 手数料率区分判定ロジック

手数料率テーブル（WS-COM-TBL：最大9件）を先頭から順に検索し、約定金額が該当する区分を特定する。

```
PERFORM VARYING I FROM 1 BY 1 UNTIL I > WS-COM-TBL-CNT
    IF WS-COM-AMT-FROM(I) <= YAKJIN-YAKJ-AMT
       AND YAKJIN-YAKJ-AMT <= WS-COM-AMT-TO(I)
        MOVE WS-COM-KBN(I)   TO WS-COM-KBN-WORK
        MOVE WS-COM-RATE(I)  TO WS-COM-RATE-WORK
        MOVE WS-COM-FIXED(I) TO WS-COM-FIXED-WORK
        MOVE WS-COM-MIN(I)   TO WS-COM-MIN-WORK
        MOVE 'Y'             TO WS-COM-RATE-FOUND
    END-IF
END-PERFORM
```

**手数料率テーブル（大蔵省令第60号 1990年4月現在）：**

| 区分 | 約定金額下限（円） | 約定金額上限（円） | 手数料率（10000分率） | 固定額（円） | 最低手数料（円） |
|-----|--------------|--------------|-----------------|-----------|--------------|
| 1 | 0 | 1,000,000 | 115 | 0 | 1,000 |
| 2 | 1,000,001 | 2,000,000 | 90 | 2,500 | 1,000 |
| 3 | 2,000,001 | 5,000,000 | 70 | 6,500 | 1,000 |
| 4 | 5,000,001 | 10,000,000 | 57 | 12,750 | 1,000 |
| 5 | 10,000,001 | 30,000,000 | 37 | 32,750 | 1,000 |
| 6 | 30,000,001 | 50,000,000 | 27 | 62,750 | 1,000 |
| 7 | 50,000,001 | 100,000,000 | 20 | 100,250 | 1,000 |
| 8 | 100,000,001 | 300,000,000 | 15 | 150,250 | 1,000 |
| 9 | 300,000,001 | 999,999,999,999 | 10 | 300,250 | 1,000 |

**注記：** WS-COM-RATE は PIC 9(3) COMP-3 で定義し、10000分率の整数値で格納する（例：1.150% → 115）。COMPUTE文では `÷ 10000` で実際の料率に変換する。

### 6.2 手数料額計算ロジック

```
【手数料額の計算（COMPUTE文）】
COMPUTE WS-COM-AMT-WORK =
    YAKJIN-YAKJ-AMT * WS-COM-RATE-WORK / 10000
    ON SIZE ERROR
        PERFORM 9900-ABEND-PROCESS
END-COMPUTE
COMPUTE WS-COM-AMT =
    FUNCTION INTEGER(WS-COM-AMT-WORK) + WS-COM-FIXED-WORK
    ON SIZE ERROR
        PERFORM 9900-ABEND-PROCESS
END-COMPUTE
※ FUNCTION INTEGER は小数点以下切り捨て（正の数に対して）

【最低手数料チェック】
IF WS-COM-AMT < WS-COM-MIN-WORK
    MOVE WS-COM-MIN-WORK TO WS-COM-AMT
    MOVE '1' TO WS-MIN-COM-FLG
ELSE
    MOVE '0' TO WS-MIN-COM-FLG
END-IF

【消費税額の計算（3%・円未満切り捨て）】
COMPUTE WS-TAX-AMT-WORK = WS-COM-AMT * 3 / 100
    ON SIZE ERROR
        PERFORM 9900-ABEND-PROCESS
END-COMPUTE
COMPUTE WS-TAX-AMT = FUNCTION INTEGER(WS-TAX-AMT-WORK)
    ON SIZE ERROR
        PERFORM 9900-ABEND-PROCESS
END-COMPUTE

【手数料合計額】
COMPUTE WS-COM-TOTAL = WS-COM-AMT + WS-TAX-AMT
    ON SIZE ERROR
        PERFORM 9900-ABEND-PROCESS
END-COMPUTE
```

**計算例（約定金額 500,000円の場合）：**

| 項目 | 計算式 | 結果 |
|-----|-------|-----|
| 手数料率区分 | 500,000 ≤ 1,000,000 → 区分1 | 区分1 |
| 手数料額 | 500,000 × 115 ÷ 10000 + 0 = 5,750 | 5,750円 |
| 最低手数料チェック | 5,750 ≥ 1,000 → 通常計算 | 5,750円 |
| 消費税額 | 5,750 × 3 ÷ 100 = 172.5 → 172 | 172円 |
| 手数料合計額 | 5,750 + 172 | 5,922円 |

**計算例（約定金額 800円の場合：最低手数料適用）：**

| 項目 | 計算式 | 結果 |
|-----|-------|-----|
| 手数料率区分 | 800 ≤ 1,000,000 → 区分1 | 区分1 |
| 手数料額（計算値） | 800 × 115 ÷ 10000 + 0 = 9.2 → 9 | 9円 |
| 最低手数料チェック | 9 < 1,000 → 最低手数料適用 | 1,000円 |
| 消費税額 | 1,000 × 3 ÷ 100 = 30 | 30円 |
| 手数料合計額 | 1,000 + 30 | 1,030円 |

### 6.3 グループブレーク集計ロジック

COMREAL（顧客コード・約定番号順ソート済み）を順次読み込み、顧客コードが変わるタイミングで集計結果をCOMAGGへ書き出す。

```
【グループブレーク判定】
IF COMREAL-CUST-CODE ≠ WS-PREV-CUST-CODE
   AND WS-PREV-CUST-CODE ≠ SPACES
    PERFORM 6100-WRITE-COMAGG
    MOVE 0 TO WS-AGG-YAKJ-CNT WS-AGG-YAKJ-AMT
              WS-AGG-COM-AMT  WS-AGG-TAX-AMT WS-AGG-COM-TOTAL
END-IF

【集計作業領域の更新】
ADD 1                 TO WS-AGG-YAKJ-CNT
ADD COMREAL-YAKJ-AMT  TO WS-AGG-YAKJ-AMT
ADD COMREAL-COM-AMT   TO WS-AGG-COM-AMT
ADD COMREAL-TAX-AMT   TO WS-AGG-TAX-AMT
ADD COMREAL-COM-TOTAL TO WS-AGG-COM-TOTAL
MOVE COMREAL-CUST-CODE TO WS-PREV-CUST-CODE
```

**注記：** EOF時に最終グループの書出しを忘れないこと。`AT END` 節内で `WS-PREV-CUST-CODE ≠ SPACES` を確認してから `6100-WRITE-COMAGG` を実行する。

### 6.4 DB2アクセス（営業日確認）

```sql
SELECT BIZDAY_FLG
  INTO :HV-BIZDAY-FLG
  FROM T_BIZDAY
 WHERE BIZDAY_DATE = :HV-PROC-DATE
```

| SQLCODE | 意味 | 処理 |
|---------|-----|-----|
| 0 | 正常取得 | HV-BIZDAY-FLG = '1' なら営業日確認OK |
| +100 | NOT FOUND（非営業日） | E002 → RC=12 |
| < 0 | DB2エラー | E301 → RC=12 |

---

## 第7章 エラー処理

### 7.1 エラーコード一覧

#### 7.1.1 ファイル・システムエラー（E001〜E099）

| エラーコード | エラー内容 | 検出条件 | 処理内容 | 復帰コード |
|-----------|---------|---------|---------|---------|
| E001 | パラメータエラー | NBATPRM形式不正・値域不正 | エラーログ出力後、処理中断 | RC=12 |
| E002 | 非営業日エラー | T_BIZDAY NOT FOUND | エラーログ出力後、処理中断 | RC=12 |
| E003 | ファイルオープンエラー（YAKJIN） | FILE STATUS ≠ '00' | エラーログ出力後、処理中断 | RC=12 |
| E004 | ファイルオープンエラー（COMMST） | FILE STATUS ≠ '00' | エラーログ出力後、処理中断 | RC=12 |
| E005 | ファイルオープンエラー（COMREAL） | FILE STATUS ≠ '00' | エラーログ出力後、処理中断 | RC=12 |
| E006 | ファイルオープンエラー（COMAGG） | FILE STATUS ≠ '00' | エラーログ出力後、処理中断 | RC=12 |
| E007 | ファイルオープンエラー（COMERR） | FILE STATUS ≠ '00' | エラーログ出力後、処理中断 | RC=12 |
| E008 | ファイルオープンエラー（NBAT030L/COMSWRK） | FILE STATUS ≠ '00' | エラーログ出力後、処理中断 | RC=12 |
| E009 | 手数料率マスタ読込エラー | FILE STATUS ≠ '00' かつ ≠ '10' | エラーログ出力後、処理中断 | RC=12 |
| E010 | 手数料率マスタ件数超過エラー | WS-COM-TBL-CNT > 9 | エラーログ出力後、処理中断 | RC=12 |
| E011 | 手数料率マスタ件数ゼロエラー | WS-COM-TBL-CNT = 0 | エラーログ出力後、処理中断 | RC=12 |
| E012 | 約定ファイル読込エラー | FILE STATUS ≠ '00' かつ ≠ '10' | エラーログ出力後、処理中断 | RC=12 |
| E013 | 手数料計算結果書出しエラー | FILE STATUS ≠ '00' | エラーログ出力後、処理中断 | RC=12 |
| E014 | ソートエラー | SORT-RETURN ≠ 0 | エラーログ出力後、処理中断 | RC=12 |
| E015 | 手数料計算結果読込エラー | FILE STATUS ≠ '00' かつ ≠ '10' | エラーログ出力後、処理中断 | RC=12 |
| E016 | 顧客別集計書出しエラー | FILE STATUS ≠ '00' | エラーログ出力後、処理中断 | RC=12 |

#### 7.1.2 データエラー（E200〜E299）

| エラーコード | エラー内容 | 検出条件 | 処理内容 | 復帰コード |
|-----------|---------|---------|---------|---------|
| E201 | 約定金額ゼロエラー | YAKJIN-YAKJ-AMT = 0 | COMERRへ書出し・WS-CNT-ERR +1・処理継続（100件超で中断） | RC=8 |
| E202 | 約定金額マイナスエラー | YAKJIN-YAKJ-AMT < 0 | COMERRへ書出し・WS-CNT-ERR +1・処理継続（100件超で中断） | RC=8 |
| E203 | 手数料率区分未定義エラー | テーブル全件検索で一致なし | COMERRへ書出し・WS-CNT-ERR +1・処理継続（100件超で中断） | RC=8 |

#### 7.1.3 DB2エラー（E300〜E399）

| エラーコード | エラー内容 | 検出条件 | 処理内容 | 復帰コード |
|-----------|---------|---------|---------|---------|
| E301 | DB2アクセスエラー（営業日確認） | SQLCODE < 0 | SQLCODEをログ出力後、処理中断 | RC=12 |

### 7.2 エラー処理の共通方針

- **致命的エラー（E001〜E016、E301）：** エラーログ（NBAT030L）へ出力後、全ファイルをCLOSEして処理中断（RC=12）
- **データエラー（E201〜E203）：** エラーファイル（COMERR）へ書き出し、処理継続。エラー件数（WS-CNT-ERR）が100件を超えた場合は処理中断（RC=12）
- **ABEND（ON SIZE ERROR）：** 9900-ABEND-PROCESS を実行し RC=16 で終了

---

## 第8章 復帰コード

| 復帰コード | 条件 | 意味 | 後続ジョブへの影響 |
|----------|-----|-----|----------------|
| 0 | WS-CNT-ERR = 0 | 正常終了（エラーなし） | NBAT040を起動 |
| 8 | WS-CNT-ERR > 0 かつ ≤ 100 | エラー終了（エラーあり・処理継続） | NBAT040を起動（COMERRファイル確認要） |
| 12 | WS-CNT-ERR > 100 または致命的エラー発生 | 異常終了（処理中断） | NBAT040起動停止。業務部・システム運用部へ連絡 |
| 16 | ABEND（ON SIZE ERROR等） | 重大異常終了 | NBAT040起動停止。システム開発部へ緊急連絡 |

---

## 付録A 関連ドキュメント

| ドキュメントID | ドキュメント名 | 関連種別 |
|-------------|-------------|---------|
| SEC-BAT-FD-003 | 手数料計算処理 機能設計書（第1分冊） | 上位ドキュメント |
| SEC-BAT-FD-003-02 | 手数料計算処理 機能設計書（第2分冊） | 上位ドキュメント |
| SEC-BAT-LD-001 | 約定ファイル ファイル設計書 | 入力ファイル |
| SEC-BAT-LD-004 | 手数料計算結果ファイル ファイル設計書 | 出力ファイル |
| SEC-BAT-JD-001-02 | 夜間バッチ ジョブ設計書 第2分冊 | NBAT030詳細 |
| SEC-BAT-PD-001 | SECB010 プログラム設計書 | 先行プログラム |
| SEC-BAT-PD-002 | SECB020 プログラム設計書 | 並列プログラム |

---

*以上*