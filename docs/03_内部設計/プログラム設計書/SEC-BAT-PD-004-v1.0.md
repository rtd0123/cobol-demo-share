# 税務計算処理 プログラム設計書

| 項目 | 内容 |
|-----|------|
| ドキュメントID | SEC-BAT-PD-004 |
| ドキュメント名 | 税務計算処理 プログラム設計書 |
| システム名 | 証券基幹システム |
| サブシステム名 | 夜間バッチサブシステム |
| 作成日 | 1993年04月01日 |
| 作成者 | 田中 一郎　システム開発部 第一開発課 |
| 承認者 | 鈴木 部長　システム開発部長 |
| 版数 | v1.0 |
| 機密区分 | 社外秘 |

## 改訂履歴

| 版数 | 改訂日 | 変更内容 | 変更者 |
|-----|-------|---------|-------|
| v1.0 | 1993年04月01日 | 初版作成 | 田中 一郎 |

---

## 第1章 概要

### 1.1 プログラム概要

| 項目 | 内容 |
|-----|------|
| プログラムID | SECB040 |
| プログラム名 | 税務計算処理 |
| ジョブID | NBAT040 |
| 言語 | VS COBOL II（IBM MVS/ESA） |
| 実行環境 | IBM 3090-600J / MVS/ESA v4.2 |
| 参照機能設計書 | SEC-BAT-FD-004（第1分冊）、SEC-BAT-FD-004-02（第2分冊） |

### 1.2 処理概要

損益計算処理（NBAT020）および手数料計算処理（NBAT030）の両方が正常終了した後に起動され、租税特別措置法第37条の11に基づく有価証券譲渡益税の源泉徴収税額を計算する。

源泉徴収選択口座（口座種別='2'）の顧客を対象に、売付約定金額の0.3%を源泉徴収税額として概算徴収する。実際の譲渡益税額（1.05%）は参考値として計算・出力する。

### 1.3 入出力ファイル一覧

| 区分 | DDName | ファイル名 | LRECL | 組織 | アクセス |
|-----|-------|---------|-------|-----|---------|
| 入力 | PLREAL | 実現損益計算結果ファイル | 200 | PS(FB) | 順次 |
| 入力 | COMREAL | 手数料計算結果ファイル | 160 | PS(FB) | 順次 |
| 入力 | CUSTMST | 顧客マスタファイル | 100 | VSAM KSDS | 順次 |
| 入力 | NBATPRM | バッチ処理パラメータファイル | 80 | PS(FB) | 順次 |
| 入出力 | WITHCUMY | 年次源泉徴収累計ファイル | 80 | VSAM KSDS | ランダム |
| 出力 | TAXREAL | 税務計算結果ファイル | 120 | PS(FB) | 順次 |
| 出力 | TAXERR | 税務計算エラーファイル | 120 | PS(FB) | 順次 |
| 出力 | NBAT040L | 処理結果ログファイル | 133 | PS(FB) | 順次 |
| ワーク | SELLWRK | 売付約定金額集計ワークファイル | 80 | PS(FB) | 順次 |
| ワーク | PLWRK | 実現損益集計ワークファイル | 80 | PS(FB) | 順次 |

### 1.4 DB2テーブル一覧

| テーブル名 | 論理名 | アクセス種別 | 用途 |
|---------|-------|-----------|-----|
| T_BIZDAY | 営業日マスタ | SELECT | 処理日付の営業日確認 |
| T_WITHHOLDING_YEAR | 年次源泉徴収確定テーブル | INSERT | 年度末の年次確定データ登録 |

---

## 第2章 モジュール構成

### 2.1 SECTIONリスト

| SECTION名 | 処理概要 |
|---------|---------|
| 0000-MAIN-PROCESS | メイン処理（全体制御） |
| 1000-INIT-PROCESS | 初期処理（時刻取得・変数初期化） |
| 1100-READ-NBATPRM | バッチ処理パラメータ読込 |
| 2000-OPEN-FILES | 全ファイルオープン |
| 3000-LOAD-CUST-TABLE | 顧客マスタ読込（源泉徴収選択口座テーブル展開） |
| 4000-AGG-SELL-AMT | 売付約定金額の顧客別集計（COMREAL→SELLWRK） |
| 4100-WRITE-SELLWRK | 売付集計ワークファイル出力 |
| 5000-AGG-PLREAL | 実現損益の顧客別集計（PLREAL→PLWRK） |
| 5100-WRITE-PLWRK | 実現損益集計ワークファイル出力 |
| 6000-CALC-WITHHOLDING | 源泉徴収税額計算（SELLWRK+PLWRK→TAXREAL） |
| 6100-SEARCH-CUST-TABLE | 源泉徴収選択口座テーブル検索 |
| 6200-WRITE-TAXREAL | 税務計算結果ファイル出力 |
| 7000-UPDATE-WITHCUMY | 年次源泉徴収累計ファイル更新 |
| 7100-YEAREND-PROCESS | 年度末処理（DB2登録・ゼロクリア） |
| 9000-WRITE-RESULT-LOG | 処理結果ログ出力 |
| 9100-CLOSE-FILES | 全ファイルクローズ |
| 9200-END-PROCESS | 終了処理（復帰コード設定・STOP RUN） |
| 9300-DB-ERROR | DB2エラー処理（RC=12） |
| 9400-FILE-ERROR | ファイルエラー処理（RC=12） |
| 9900-ABEND-PROCESS | 異常終了処理（RC=16） |

---

## 第3章 処理フロー

### 3.1 メイン処理フロー（擬似コード）

```
0000-MAIN-PROCESS:
    PERFORM 1000-INIT-PROCESS
    PERFORM 1100-READ-NBATPRM
    PERFORM 2000-OPEN-FILES
    PERFORM 3000-LOAD-CUST-TABLE

    --- フェーズ1: 売付約定金額の顧客別集計（COMREAL→SELLWRK） ---
    PERFORM UNTIL COMREAL-EOF
        PERFORM 4000-AGG-SELL-AMT
    END-PERFORM
    最終グループの集計結果をSELLWRKへ書出し

    --- フェーズ2: 実現損益の顧客別集計（PLREAL→PLWRK） ---
    PERFORM UNTIL PLREAL-EOF
        PERFORM 5000-AGG-PLREAL
    END-PERFORM
    最終グループの集計結果をPLWRKへ書出し

    --- フェーズ3: SELLWRK/PLWRK再オープン・源泉徴収税額計算 ---
    CLOSE SELLWRK, PLWRK
    OPEN INPUT SELLWRK, PLWRK
    先読み（SELLWRK・PLWRK各1件）
    PERFORM UNTIL SELLWRK-EOF
        PERFORM 6000-CALC-WITHHOLDING
    END-PERFORM

    --- フェーズ4: TAXREAL再オープン・年次累計更新 ---
    CLOSE TAXREAL
    OPEN INPUT TAXREAL
    PERFORM UNTIL TAXREAL-EOF
        PERFORM 7000-UPDATE-WITHCUMY
    END-PERFORM

    --- フェーズ5: 年度末処理 ---
    IF WS-IS-YEAR-END
        PERFORM 7100-YEAREND-PROCESS
    END-IF

    PERFORM 9000-WRITE-RESULT-LOG
    PERFORM 9100-CLOSE-FILES
    PERFORM 9200-END-PROCESS
```

### 3.2 売付約定金額集計フロー（4000-AGG-SELL-AMT）

```
4000-AGG-SELL-AMT:
    売買区分 ≠ '2'（売付）の場合：スキップ（次レコード読込）

    グループブレーク判定（顧客コード変化）：
        WS-PREV-CUST-CODE2 ≠ SPACES かつ
        COMREAL-CUST-CODE ≠ WS-PREV-CUST-CODE2 の場合：
            PERFORM 4100-WRITE-SELLWRK
            集計作業域をゼロクリア

    集計加算：
        WS-AGG-SELL-AMT ← WS-AGG-SELL-AMT + COMREAL-EXEC-AMT
        WS-AGG-SELL-CNT ← WS-AGG-SELL-CNT + 1
    WS-PREV-CUST-CODE2 ← COMREAL-CUST-CODE

    次レコード読込（COMREAL）
```

### 3.3 源泉徴収税額計算フロー（6000-CALC-WITHHOLDING）

```
6000-CALC-WITHHOLDING:
    【口座種別チェック】
    PERFORM 6100-SEARCH-CUST-TABLE
    → 見つからない場合（一般口座）：
        次レコード読込（SELLWRK）
        EXIT

    → 見つかった場合（源泉徴収選択口座）：

    【実現損益の取得（マッチング）】
    PLWRK-EOF = '0' かつ
    PLWRK-CUST-CODE = SELLWRK-CUST-CODE の場合：
        WS-PL-AMT-TOTAL ← PLWRK-PL-AMT
        次レコード読込（PLWRK）
    それ以外：
        WS-PL-AMT-TOTAL ← 0

    【源泉徴収税額の計算】
    WS-SELL-AMT-TOTAL ← SELLWRK-SELL-AMT
    WS-WITHHOLDING-TAX ← WS-SELL-AMT-TOTAL × 3 ÷ 1000（円未満切り捨て）

    【実際の譲渡益税額の計算（参考値）】
    WS-PL-AMT-TOTAL > 0 の場合：
        WS-ACTUAL-TAX ← WS-PL-AMT-TOTAL × 105 ÷ 10000（円未満切り捨て）
    それ以外：
        WS-ACTUAL-TAX ← 0

    【過不足額の計算（参考値）】
    WS-OVER-UNDER-TAX ← WS-WITHHOLDING-TAX - WS-ACTUAL-TAX

    PERFORM 6200-WRITE-TAXREAL

    カウンタ・集計加算
    次レコード読込（SELLWRK）
```

---

## 第4章 主要処理ロジック

### 4.1 源泉徴収税額の計算

```cobol
*    --- 源泉徴収税額計算（売付約定金額 × 0.3%、円未満切り捨て） ---
     COMPUTE WS-CALC-WORK-AMT =
         WS-SELL-AMT-TOTAL * 3 / 1000
         ON SIZE ERROR
             MOVE 'E018' TO WS-ERR-CODE
             PERFORM 9400-FILE-ERROR
     END-COMPUTE
     COMPUTE WS-WITHHOLDING-TAX =
         FUNCTION INTEGER(WS-CALC-WORK-AMT)
         ON SIZE ERROR
             MOVE 'E018' TO WS-ERR-CODE
             PERFORM 9400-FILE-ERROR
     END-COMPUTE
```

### 4.2 実際の譲渡益税額の計算（参考値）

```cobol
*    --- 実際の譲渡益税額計算（実現損益 × 1.05%、円未満切り捨て） ---
     IF WS-PL-AMT-TOTAL > ZERO
         COMPUTE WS-CALC-WORK-AMT2 =
             WS-PL-AMT-TOTAL * 105 / 10000
             ON SIZE ERROR
                 MOVE 'E018' TO WS-ERR-CODE
                 PERFORM 9400-FILE-ERROR
         END-COMPUTE
         COMPUTE WS-ACTUAL-TAX =
             FUNCTION INTEGER(WS-CALC-WORK-AMT2)
             ON SIZE ERROR
                 MOVE 'E018' TO WS-ERR-CODE
                 PERFORM 9400-FILE-ERROR
         END-COMPUTE
     ELSE
         MOVE ZERO TO WS-ACTUAL-TAX
     END-IF
```

### 4.3 源泉徴収選択口座テーブル検索（線形探索）

```cobol
*    --- 源泉徴収選択口座テーブル検索 ---
     MOVE 'N' TO WS-CUST-FOUND-FLG
     PERFORM VARYING WS-CUST-TBL-IDX FROM 1 BY 1
             UNTIL WS-CUST-TBL-IDX > WS-CUST-TBL-CNT
         IF TB-CUST-CODE(WS-CUST-TBL-IDX) = SELLWRK-CUST-CODE
             MOVE 'Y' TO WS-CUST-FOUND-FLG
             STOP PERFORM
         END-IF
     END-PERFORM
```

### 4.4 年次累計ファイル更新（VSAM KSDS ランダムアクセス）

```cobol
*    --- WITHCUMY ランダム読込・更新 ---
     MOVE TAXREAL-CUST-CODE TO WITHCUMY-CUST-CODE
     READ WITHCUMY
     IF WS-WITHCUMY-STATUS = DC-STATUS-NORMAL
*        既存レコード更新
         ADD TAXREAL-SELL-AMT       TO WITHCUMY-YEAR-SELL-AMT
         ADD TAXREAL-WITHHOLDING-TAX TO WITHCUMY-YEAR-WITH-TAX
         ADD TAXREAL-ACTUAL-TAX     TO WITHCUMY-YEAR-ACTUAL-TAX
         MOVE WS-PROC-DATE          TO WITHCUMY-LAST-UPD-DATE
         REWRITE WITHCUMY-RECORD
         IF WS-WITHCUMY-STATUS NOT = DC-STATUS-NORMAL
             MOVE 'E020' TO WS-ERR-CODE
             PERFORM 9400-FILE-ERROR
         END-IF
     ELSE
         IF WS-WITHCUMY-STATUS = DC-STATUS-NOT-FOUND
*            新規レコード追加
             MOVE TAXREAL-SELL-AMT       TO WITHCUMY-YEAR-SELL-AMT
             MOVE TAXREAL-WITHHOLDING-TAX TO WITHCUMY-YEAR-WITH-TAX
             MOVE TAXREAL-ACTUAL-TAX     TO WITHCUMY-YEAR-ACTUAL-TAX
             MOVE WS-PROC-DATE           TO WITHCUMY-FIRST-DATE
             MOVE WS-PROC-DATE           TO WITHCUMY-LAST-UPD-DATE
             WRITE WITHCUMY-RECORD
             IF WS-WITHCUMY-STATUS NOT = DC-STATUS-NORMAL
                 MOVE 'E021' TO WS-ERR-CODE
                 PERFORM 9400-FILE-ERROR
             END-IF
         ELSE
             MOVE 'E022' TO WS-ERR-CODE
             PERFORM 9400-FILE-ERROR
         END-IF
     END-IF
```

### 4.5 年度末処理（DB2 INSERT）

```cobol
*    --- T_WITHHOLDING_YEAR へ年次確定データ登録 ---
     EXEC SQL
         INSERT INTO T_WITHHOLDING_YEAR (
             PROC_YEAR,
             CUST_CODE,
             YEAR_SELL_AMT,
             YEAR_WITHHOLDING,
             YEAR_ACTUAL_TAX,
             CREATE_DATE
         ) VALUES (
             :WS-HV-PROC-YEAR,
             :WS-HV-CUST-CODE,
             :WS-HV-YEAR-SELL-AMT,
             :WS-HV-YEAR-WITH-TAX,
             :WS-HV-YEAR-ACTUAL-TAX,
             :WS-HV-PROC-DATE
         )
     END-EXEC
     IF SQLCODE < 0
         MOVE 'E301' TO WS-ERR-CODE
         MOVE SQLCODE TO WS-SQLCODE-DISP
         PERFORM 9300-DB-ERROR
     END-IF
```

---

## 第5章 データ定義

### 5.1 主要WORKING-STORAGE変数

#### 定数定義

| 変数名 | PIC | VALUE | 説明 |
|-------|-----|-------|-----|
| DC-STATUS-NORMAL | XX | '00' | ファイルステータス正常 |
| DC-STATUS-EOF | XX | '10' | ファイルステータスEOF |
| DC-STATUS-NOT-FOUND | XX | '23' | ファイルステータスキー未発見 |
| DC-MAX-ERROR-CNT | 9(3) | 100 | 最大エラー件数 |
| DC-PGMID | X(7) | 'SECB040' | プログラムID |
| DC-MAX-CUST-CNT | 9(6) | 500000 | 顧客テーブル最大件数 |
| DC-WITH-RATE-NUM | 9(1) | 3 | 源泉徴収率分子（3/1000=0.3%） |
| DC-WITH-RATE-DEN | 9(4) | 1000 | 源泉徴収率分母 |
| DC-ACTUAL-RATE-NUM | 9(3) | 105 | 実際の税率分子（105/10000=1.05%） |
| DC-ACTUAL-RATE-DEN | 9(5) | 10000 | 実際の税率分母 |

#### FILE STATUS変数

| 変数名 | PIC | 対応ファイル |
|-------|-----|-----------|
| WS-PLREAL-STATUS | XX | PLREAL |
| WS-COMREAL-STATUS | XX | COMREAL |
| WS-CUSTMST-STATUS | XX | CUSTMST |
| WS-NBATPRM-STATUS | XX | NBATPRM |
| WS-WITHCUMY-STATUS | XX | WITHCUMY |
| WS-TAXREAL-STATUS | XX | TAXREAL |
| WS-TAXERR-STATUS | XX | TAXERR |
| WS-NBAT040L-STATUS | XX | NBAT040L |
| WS-SELLWRK-STATUS | XX | SELLWRK |
| WS-PLWRK-STATUS | XX | PLWRK |

#### EOFフラグ

| 変数名 | 88レベル条件名 | 説明 |
|-------|------------|-----|
| WS-COMREAL-EOF | COMREAL-EOF / COMREAL-NOT-EOF | 手数料計算結果EOF |
| WS-PLREAL-EOF | PLREAL-EOF / PLREAL-NOT-EOF | 実現損益結果EOF |
| WS-SELLWRK-EOF | SELLWRK-EOF / SELLWRK-NOT-EOF | 売付集計ワークEOF |
| WS-PLWRK-EOF | PLWRK-EOF / PLWRK-NOT-EOF | 損益集計ワークEOF |
| WS-TAXREAL-EOF | TAXREAL-EOF / TAXREAL-NOT-EOF | 税務計算結果EOF（累計更新用） |
| WS-WITHCUMY-EOF | WITHCUMY-EOF / WITHCUMY-NOT-EOF | 年次累計EOF（年度末処理用） |

#### 処理カウンタ

| 変数名 | PIC | 説明 |
|-------|-----|-----|
| WS-CNT-COMREAL-IN | 9(9) | 手数料計算結果入力件数 |
| WS-CNT-PLREAL-IN | 9(9) | 実現損益結果入力件数 |
| WS-CNT-CUST-IN | 9(9) | 処理対象顧客数 |
| WS-CNT-TAX-OUT | 9(9) | 税務計算結果出力件数 |
| WS-CNT-YEAREND | 9(9) | 年次確定処理件数 |
| WS-CNT-ERR | 9(9) | エラー件数 |

#### 金額集計

| 変数名 | PIC | 説明 |
|-------|-----|-----|
| WS-AMT-SELL-TOTAL | S9(15) COMP-3 | 売付金額合計 |
| WS-AMT-WITH-TOTAL | S9(12) COMP-3 | 源泉徴収税額合計 |
| WS-AMT-ACTUAL-TOTAL | S9(12) COMP-3 | 実際の譲渡益税額合計（参考値） |

#### 源泉徴収選択口座テーブル

| 変数名 | PIC | 説明 |
|-------|-----|-----|
| WS-CUST-TBL-CNT | 9(6) | テーブル件数 |
| WS-CUST-TBL-IDX | 9(6) | 検索インデックス |
| WS-CUST-TBL OCCURS 500000 | - | 顧客テーブル本体 |
| TB-CUST-CODE(I) | X(7) | 顧客コード |
| TB-CUST-ACCT-TYPE(I) | X(1) | 口座種別 |

#### 計算作業域

| 変数名 | PIC | 説明 |
|-------|-----|-----|
| WS-SELL-AMT-TOTAL | 9(12) COMP-3 | 顧客別売付金額合計 |
| WS-PL-AMT-TOTAL | S9(15) COMP-3 | 顧客別実現損益合計 |
| WS-WITHHOLDING-TAX | 9(9) COMP-3 | 源泉徴収税額 |
| WS-ACTUAL-TAX | 9(9) COMP-3 | 実際の譲渡益税額（参考値） |
| WS-OVER-UNDER-TAX | S9(9) COMP-3 | 過不足額（参考値） |
| WS-CALC-WORK-AMT | 9(15) COMP-3 | 計算作業域1 |
| WS-CALC-WORK-AMT2 | 9(15) COMP-3 | 計算作業域2 |

#### グループブレーク制御

| 変数名 | PIC | 説明 |
|-------|-----|-----|
| WS-PREV-CUST-CODE2 | X(7) | COMREAL集計用前回顧客コード |
| WS-PREV-CUST-CODE3 | X(7) | PLREAL集計用前回顧客コード |
| WS-AGG-SELL-AMT | 9(12) COMP-3 | 売付金額集計作業域 |
| WS-AGG-SELL-CNT | 9(5) COMP-3 | 売付件数集計作業域 |
| WS-AGG-PL-AMT | S9(15) COMP-3 | 実現損益集計作業域 |
| WS-AGG-PL-GAIN | S9(15) COMP-3 | 売却益集計作業域 |
| WS-AGG-PL-LOSS | S9(15) COMP-3 | 売却損集計作業域 |

### 5.2 主要レコード定義

#### TAXREALレコード（税務計算結果ファイル、120バイト）

| フィールド名 | PIC | バイト | 説明 |
|-----------|-----|-------|-----|
| TAXREAL-PROC-DATE | X(8) | 8 | 処理日付 |
| TAXREAL-CUST-CODE | X(7) | 7 | 顧客コード |
| TAXREAL-SELL-CNT | 9(5) COMP-3 | 3 | 売付約定件数 |
| TAXREAL-SELL-AMT | 9(12) COMP-3 | 7 | 売付金額合計 |
| TAXREAL-PL-AMT | S9(15) COMP-3 | 8 | 実現損益合計 |
| TAXREAL-WITHHOLDING-TAX | 9(9) COMP-3 | 5 | 源泉徴収税額 |
| TAXREAL-ACTUAL-TAX | 9(9) COMP-3 | 5 | 実際の譲渡益税額（参考値） |
| TAXREAL-OVER-UNDER-TAX | S9(9) COMP-3 | 5 | 過不足額（参考値） |
| TAXREAL-ACCT-TYPE | X(1) | 1 | 口座種別（'2'固定） |
| FILLER | X(71) | 71 | 予備 |

#### SELLWRKレコード（売付集計ワーク、80バイト）

| フィールド名 | PIC | バイト | 説明 |
|-----------|-----|-------|-----|
| SELLWRK-CUST-CODE | X(7) | 7 | 顧客コード |
| SELLWRK-SELL-AMT | 9(12) COMP-3 | 7 | 売付金額合計 |
| SELLWRK-SELL-CNT | 9(5) COMP-3 | 3 | 売付件数 |
| FILLER | X(63) | 63 | 予備 |

#### PLWRKレコード（実現損益集計ワーク、80バイト）

| フィールド名 | PIC | バイト | 説明 |
|-----------|-----|-------|-----|
| PLWRK-CUST-CODE | X(7) | 7 | 顧客コード |
| PLWRK-PL-AMT | S9(15) COMP-3 | 8 | 実現損益合計 |
| PLWRK-PL-GAIN | S9(15) COMP-3 | 8 | 売却益合計 |
| PLWRK-PL-LOSS | S9(15) COMP-3 | 8 | 売却損合計 |
| FILLER | X(49) | 49 | 予備 |

#### WITHCUMYレコード（年次源泉徴収累計ファイル、80バイト）

| フィールド名 | PIC | バイト | 説明 |
|-----------|-----|-------|-----|
| WITHCUMY-CUST-CODE | X(7) | 7 | 顧客コード（キー） |
| WITHCUMY-YEAR-SELL-AMT | 9(12) COMP-3 | 7 | 年間売付金額合計 |
| WITHCUMY-YEAR-WITH-TAX | 9(9) COMP-3 | 5 | 年間源泉徴収税額合計 |
| WITHCUMY-YEAR-ACTUAL-TAX | 9(9) COMP-3 | 5 | 年間実際の譲渡益税額合計 |
| WITHCUMY-FIRST-DATE | X(8) | 8 | 初回登録日付 |
| WITHCUMY-LAST-UPD-DATE | X(8) | 8 | 最終更新日付 |
| FILLER | X(32) | 32 | 予備 |

---

## 第6章 エラーコード一覧

### 6.1 ファイルエラー（E001〜E099）

| エラーコード | エラー名称 | 発生条件 | 処理方式 | RC |
|-----------|---------|---------|---------|---|
| E001 | パラメータエラー | パラメータファイルの形式不正・値域不正 | 致命的エラー | 12 |
| E002 | 非営業日エラー | 処理日付が営業日マスタに存在しない | 致命的エラー | 12 |
| E003 | PLREALオープンエラー | 実現損益結果ファイルのオープン失敗 | 致命的エラー | 12 |
| E004 | COMREALオープンエラー | 手数料計算結果ファイルのオープン失敗 | 致命的エラー | 12 |
| E005 | CUSTMSTオープンエラー | 顧客マスタファイルのオープン失敗 | 致命的エラー | 12 |
| E006 | WITHCUMYオープンエラー | 年次累計ファイルのオープン失敗 | 致命的エラー | 12 |
| E007 | TAXREALオープンエラー | 税務計算結果ファイルのオープン失敗 | 致命的エラー | 12 |
| E008 | TAXERRオープンエラー | エラーファイルのオープン失敗 | 致命的エラー | 12 |
| E009 | その他オープンエラー | ログ・ワークファイルのオープン失敗 | 致命的エラー | 12 |
| E010 | 顧客マスタ読込エラー | 顧客マスタファイルの読込失敗 | 致命的エラー | 12 |
| E011 | 顧客マスタ件数超過 | 源泉徴収選択口座が50万件超過 | 致命的エラー | 12 |
| E012 | COMREAL読込エラー | 手数料計算結果ファイルの読込失敗 | 致命的エラー | 12 |
| E013 | SELLWRK書出しエラー | 売付集計ワークへの書出し失敗 | 致命的エラー | 12 |
| E015 | PLREAL読込エラー | 実現損益計算結果ファイルの読込失敗 | 致命的エラー | 12 |
| E016 | PLWRK書出しエラー | 実現損益集計ワークへの書出し失敗 | 致命的エラー | 12 |
| E018 | TAXREAL書出しエラー | 税務計算結果ファイルへの書出し失敗 | 致命的エラー | 12 |
| E019 | TAXREAL読込エラー | 累計更新処理中の読込失敗 | 致命的エラー | 12 |
| E020 | WITHCUMY REWRITEエラー | 年次累計ファイルのREWRITE失敗 | 致命的エラー | 12 |
| E021 | WITHCUMY WRITEエラー | 年次累計ファイルへの新規WRITE失敗 | 致命的エラー | 12 |
| E022 | WITHCUMY VSAMエラー | 年次累計ファイルのその他VSAMエラー | 致命的エラー | 12 |
| E024 | 年次累計クリアエラー | 年次累計ファイルのゼロクリア失敗 | 致命的エラー | 12 |

### 6.2 DB2エラー（E300〜E399）

| エラーコード | エラー名称 | 発生条件 | 処理方式 | RC |
|-----------|---------|---------|---------|---|
| E301 | DB2 INSERTエラー | T_WITHHOLDING_YEAR へのINSERT失敗 | 致命的エラー | 12 |

---

## 第7章 復帰コード定義

| RC | 意味 | 条件 |
|----|-----|-----|
| 0 | 正常終了 | エラー件数 = 0 |
| 8 | 継続エラー | エラー件数 > 0 かつ ≤ 100 |
| 12 | 致命的エラー | エラー件数 > 100、またはE001〜E024・E301発生 |
| 16 | 異常終了（ABEND） | 予期しない例外発生 |

---

## 付録A 関連ドキュメント一覧

| ドキュメントID | ドキュメント名 | 関連種別 |
|-------------|-------------|---------|
| SEC-BAT-FD-004 | 税務計算処理 機能設計書（第1分冊） | 上位ドキュメント |
| SEC-BAT-FD-004-02 | 税務計算処理 機能設計書（第2分冊） | 上位ドキュメント |
| SEC-BAT-LD-003 | 損益計算結果ファイル ファイル設計書 | 入力ファイル |
| SEC-BAT-LD-004 | 手数料計算結果ファイル ファイル設計書 | 入力ファイル |
| SEC-BAT-PD-002 | 損益計算処理 プログラム設計書 | 先行処理 |
| SEC-BAT-PD-003 | 手数料計算処理 プログラム設計書 | 先行処理 |

---

*END OF DOCUMENT*