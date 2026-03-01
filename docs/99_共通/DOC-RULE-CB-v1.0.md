# COBOLコーディング規約書

| 項目 | 内容 |
|-----|------|
| ドキュメントID | DOC-RULE-CB |
| ドキュメント名 | COBOLコーディング規約書 |
| システム名 | 証券基幹システム |
| サブシステム名 | 共通 |
| 作成日 | 1990年04月01日 |
| 作成者 | システム開発部 |
| 承認者 | システム開発部長 |
| 版数 | v1.0 |
| 機密区分 | 社外秘 |

## 改訂履歴

| 版数 | 改訂日 | 変更内容 | 変更者 |
|-----|-------|---------|-------|
| v1.0 | 1990年04月01日 | 初版作成 | システム開発部 |

---

## 1. 目的・適用範囲

### 1.1 目的

本規約は、証券基幹システム 夜間バッチサブシステムにおけるCOBOLプログラムのコーディングに関する規約を定めるものである。本規約に従いコーディングすることで、以下を実現する。

- プログラムの可読性・保守性の確保
- 開発担当者間のコーディングスタイルの統一
- バグの作り込み防止
- 将来の保守・改修時における品質の維持

### 1.2 適用範囲

本規約は、本システムの開発プロジェクトにおいて作成するすべてのCOBOLプログラムに適用する。

**対象言語：** IBM VS COBOL II Version 1.3.1
**対象環境：** IBM MVS/ESA Version 3.1.3
**対象プログラム：** 夜間バッチサブシステムの全COBOLプログラム（SECB001〜SECB099）

### 1.3 関連ドキュメント

| ドキュメントID | ドキュメント名 | 説明 |
|-------------|-------------|------|
| DOC-RULE-001 | ドキュメント作成規約 | 共通ドキュメント作成ルール |
| DOC-TERM-001 | 業務用語集・略語集 | 業務用語・システム略語の定義 |
| DOC-RULE-PD | プログラム設計書 作成規約 | プログラム設計書の固有ルール |
| DOC-RULE-CD | JCL設計書 作成規約 | JCL設計書の固有ルール |
| SEC-BAT-SD-001 | システム方式設計書 | 開発標準・コーディング方針 |

---

## 2. ソースコードの物理形式

### 2.1 カラム割り当て

IBM VS COBOL IIのソースコードは、以下のカラム割り当てに従うこと。

| カラム | 用途 | 規約 |
|-------|-----|-----|
| 1〜6 | 行番号 | 使用しない（スペース固定）。SCLMによる管理番号は自動付与 |
| 7 | 標識領域 | `*`：コメント行、`/`：改ページ、`-`：継続行、スペース：通常行 |
| 8〜11 | A領域 | DIVISION・SECTION・段落名・FD・01レベルを記述する |
| 12〜72 | B領域 | 文・句・その他の記述を行う |
| 73〜80 | プログラム識別領域 | 使用しない（スペース固定） |

### 2.2 1行の文字数

1行は72カラム以内に収めること。72カラムを超える場合は継続行（カラム7に`-`）を使用すること。

### 2.3 文字コード

ソースコードはEBCDIC（IBM日本語）で記述すること。コメント・リテラル以外の箇所に全角文字を使用してはならない。

---

## 3. プログラム構造

### 3.1 DIVISION構成

COBOLプログラムは以下の4つのDIVISIONで構成すること。各DIVISIONはA領域（カラム8）から記述すること。

```
 IDENTIFICATION DIVISION.
 ENVIRONMENT DIVISION.
 DATA DIVISION.
 PROCEDURE DIVISION.
```

### 3.2 IDENTIFICATION DIVISION

IDENTIFICATION DIVISIONには以下の項目を必ず記載すること。

```
 IDENTIFICATION DIVISION.
 PROGRAM-ID.    SECB010.
*
*  プログラム名  ：残高更新処理
*  プログラムID  ：SECB010
*  作成日        ：1990年04月01日
*  作成者        ：田中 一郎  システム開発部 第一開発課
*  対応機能設計書：SEC-BAT-FD-001
*  対応ジョブID  ：NBAT010
*
*  処理概要：
*    当日受渡分の約定データをもとに、顧客の有価証券残高を更新する。
*    前日残高ファイル（CUSTBAL）と約定ファイル（YAKJIN）を入力とし、
*    当日確定残高ファイル（CUSTBALO）を出力する。
*    残高マイナスエラー発生時はエラーファイル（BALKERR）に書き出し、
*    処理を継続する。エラー件数が100件を超えた場合は処理を中断する。
*
*  変更履歴：
*    1990/04/01  田中 一郎  初版作成
*
```

PROGRAM-IDには `DOC-TERM-001` のプログラムID体系（SEC + サブシステム略称1文字 + 連番3桁）に従ったプログラムIDを記載すること。

### 3.3 ENVIRONMENT DIVISION

ENVIRONMENT DIVISIONには以下のSECTIONを記述すること。

```
 ENVIRONMENT DIVISION.
 CONFIGURATION SECTION.
 SOURCE-COMPUTER. IBM-370.
 OBJECT-COMPUTER. IBM-370.
 INPUT-OUTPUT SECTION.
 FILE-CONTROL.
     SELECT YAKJIN   ASSIGN TO YAKJIN
                     FILE STATUS IS WS-YAKJIN-STATUS.
     SELECT CUSTBAL  ASSIGN TO CUSTBAL
                     FILE STATUS IS WS-CUSTBAL-STATUS.
     SELECT BALKOUT  ASSIGN TO BALKOUT
                     FILE STATUS IS WS-BALKOUT-STATUS.
     SELECT BALKERR  ASSIGN TO BALKERR
                     FILE STATUS IS WS-BALKERR-STATUS.
```

- `SELECT`文のファイル名（論理ファイル名）はDDNameと一致させること
- すべての入出力ファイルに `FILE STATUS` 句を指定すること
- `FILE STATUS` 変数名は `WS-[DDName]-STATUS` の形式とすること

### 3.4 DATA DIVISION

DATA DIVISIONは以下のSECTIONで構成すること。

| SECTION | 用途 |
|---------|-----|
| FILE SECTION | ファイルのFD定義・レコード定義 |
| WORKING-STORAGE SECTION | プログラム内で使用する変数・定数・作業域の定義 |
| LINKAGE SECTION | サブプログラム呼び出し時のパラメータ定義（必要な場合のみ） |

### 3.5 PROCEDURE DIVISION

PROCEDURE DIVISIONは構造化プログラミングの原則に従い、以下の構成とすること。

```
 PROCEDURE DIVISION.
*
 0000-MAIN-PROCESS SECTION.
*---------------------------------------------------------------
*  メイン処理
*---------------------------------------------------------------
     PERFORM 1000-INIT
     PERFORM 2000-OPEN-FILES
     PERFORM 3000-LOAD-MASTER
     PERFORM 4000-MAIN-LOOP
         UNTIL WS-CUSTBAL-EOF = 'Y'
     PERFORM 8000-CLOSE-FILES
     PERFORM 9000-END-PROCESS
     STOP RUN.
```

---

## 4. 命名規則

### 4.1 プログラムID

```
SEC + [サブシステム略称1文字] + [連番3桁]

例：
  SECB010  ← バッチサブシステム プログラム010番（残高更新処理）
  SECB020  ← バッチサブシステム プログラム020番（損益計算処理）
  SECB030  ← バッチサブシステム プログラム030番（手数料計算処理）
```

サブシステム略称は `DOC-TERM-001` の「サブシステム略称」に従うこと。

### 4.2 段落名（SECTION名・段落名）

段落名は以下の形式とすること。

```
[4桁数字]-[処理名（英大文字・ハイフン区切り）]
```

**命名例：**

| 段落名 | 処理内容 |
|-------|---------|
| `0000-MAIN-PROCESS` | メイン処理（エントリポイント） |
| `1000-INIT` | 初期化処理 |
| `2000-OPEN-FILES` | ファイルオープン処理 |
| `3000-LOAD-MASTER` | マスタデータ読込処理 |
| `4000-MAIN-LOOP` | 主処理ループ |
| `4100-READ-CUSTBAL` | 前日残高ファイルREAD |
| `4200-READ-YAKJIN` | 約定ファイルREAD |
| `5000-UPDATE-BALANCE` | 有価証券残高更新処理 |
| `5100-CALC-UNIT-PRICE` | 取得単価計算処理 |
| `6000-UPDATE-CASH` | 現金残高更新処理 |
| `7000-WRITE-BALKOUT` | 当日残高確定ファイル書出し |
| `7100-WRITE-BALKERR` | 残高エラーファイル書出し |
| `7900-WRITE-RESULT-LOG` | 処理結果ログ出力 |
| `8000-CLOSE-FILES` | ファイルクローズ処理 |
| `9000-END-PROCESS` | 終了処理 |
| `9100-DB-ERROR` | DB2エラー処理（共通） |
| `9200-FILE-ERROR` | ファイルエラー処理（共通） |
| `9500-WRITE-ERROR-LOG` | エラーログ書出し処理 |
| `9600-WTO-NOTIFY` | WTOオペレータ通知処理 |
| `9900-ABEND-PROCESS` | 異常終了処理 |

**番号体系の規則：**

| 番号帯 | 用途 |
|-------|-----|
| 0000 | メイン処理（エントリポイント） |
| 1000〜1999 | 初期化・前処理 |
| 2000〜2999 | ファイルオープン・クローズ |
| 3000〜3999 | マスタ読込・テーブル展開 |
| 4000〜4999 | 主処理ループ・ファイルREAD |
| 5000〜5999 | 業務処理（計算・判定）前半 |
| 6000〜6999 | 業務処理（計算・判定）後半 |
| 7000〜7999 | 出力処理（書出し・ログ） |
| 8000〜8999 | 後処理（クローズ・集計） |
| 9000〜9099 | 終了処理 |
| 9100〜9499 | 共通エラー処理 |
| 9500〜9899 | 共通出力処理（ログ・通知） |
| 9900〜9999 | 異常終了処理 |

### 4.3 データ名（変数名）

データ名は以下の規則に従うこと。

#### 4.3.1 プレフィックス規則

| プレフィックス | 用途 | 例 |
|------------|-----|---|
| `WS-` | WORKING-STORAGE SECTIONの変数 | `WS-ERROR-CNT` |
| `[DDName]-` | FILE SECTIONのレコードフィールド | `YAKJIN-CUST-CODE` |
| `WS-[DDName]-STATUS` | ファイルのFILE STATUS変数 | `WS-YAKJIN-STATUS` |
| `WS-[DDName]-EOF` | ファイルのEOFフラグ | `WS-YAKJIN-EOF` |
| `TB-` | メモリ上のテーブル（配列） | `TB-STK-MST` |
| `DC-` | 定数（VALUE句で初期値固定） | `DC-MAX-ERROR-CNT` |

#### 4.3.2 変数名の命名規則

- 業務的な意味が分かる名称とすること
- 略語は `DOC-TERM-001` の略語集に従うこと
- 英大文字・数字・ハイフンのみ使用すること（英小文字は使用しない）
- ハイフンで単語を区切ること
- 最大30文字以内とすること

**命名例：**

| 変数名 | 意味 |
|-------|-----|
| `WS-ERROR-CNT` | エラー件数カウンタ |
| `WS-NORMAL-CNT` | 正常処理件数カウンタ |
| `WS-WARN-CNT` | 警告件数カウンタ |
| `WS-TODAY-DATE` | 当日日付（YYYYMMDD） |
| `WS-HOLD-QTY` | 保有数量（計算用） |
| `WS-BUY-QTY` | 買付数量合計 |
| `WS-SELL-QTY` | 売付数量合計 |
| `WS-EXEC-PRICE` | 約定単価（計算用） |
| `WS-EXEC-AMT` | 約定金額（計算用） |
| `WS-CUST-CODE` | 顧客コード（作業域） |
| `WS-STK-CODE` | 銘柄コード（作業域） |
| `WS-RETURN-CODE` | 復帰コード |
| `DC-MAX-ERROR-CNT` | エラー件数上限値（定数） |
| `DC-BUYSELL-BUY` | 売買区分：買付（定数 `'1'`） |
| `DC-BUYSELL-SELL` | 売買区分：売付（定数 `'2'`） |
| `DC-STATUS-NORMAL` | FILE STATUS 正常値（定数 `'00'`） |
| `DC-STATUS-EOF` | FILE STATUS EOF値（定数 `'10'`） |

#### 4.3.3 フラグ変数の規則

フラグ変数は以下の規則に従うこと。

| 規則 | 内容 |
|-----|------|
| 変数名 | `WS-[対象]-[状態]` の形式とする |
| データ型 | `PIC X(1)` を使用する |
| 値 | `'Y'`：真（ON）、`'N'`：偽（OFF）を標準とする |

条件名（88レベル）を定義することで、IF文の可読性を高めること。

```
 01  WS-EOF-FLAGS.
     05  WS-YAKJIN-EOF         PIC X(1)  VALUE 'N'.
         88  YAKJIN-EOF                  VALUE 'Y'.
         88  YAKJIN-NOT-EOF              VALUE 'N'.
     05  WS-CUSTBAL-EOF        PIC X(1)  VALUE 'N'.
         88  CUSTBAL-EOF                 VALUE 'Y'.
         88  CUSTBAL-NOT-EOF             VALUE 'N'.
```

### 4.4 ファイルレコード名

FILE SECTIONのFD定義に続くレコード名は以下の形式とすること。

```
[DDName]-RECORD

例：
  YAKJIN-RECORD
  CUSTBAL-RECORD
  BALKOUT-RECORD
  BALKERR-RECORD
```

各フィールド名は `[DDName]-[フィールド略称]` の形式とすること。フィールド略称は `DOC-TERM-001` の略語集に従い、業務的な意味が分かる名称とすること。

---

## 5. DATA DIVISION コーディング規則

### 5.1 レベル番号の使用規則

| レベル番号 | 用途 |
|----------|-----|
| 01 | レコード定義・グループ項目の最上位 |
| 05 | 第1階層の項目 |
| 10 | 第2階層の項目 |
| 15 | 第3階層の項目 |
| 77 | 独立データ項目（使用を最小限にすること） |
| 88 | 条件名 |

レベル番号は5刻みで使用すること（01、05、10、15、20…）。将来の項目追加に備えて間隔を確保すること。

### 5.2 データ型（PICTURE句）の使用規則

| データ種別 | 使用するPICTURE句 | 使用するUSAGE句 | 備考 |
|----------|---------------|-------------|-----|
| 英数字項目 | `PIC X(n)` | （省略） | 文字データ・コード類 |
| 数字項目（表示用） | `PIC 9(n)` | （省略） | 帳票出力・ログ出力用 |
| 数字項目（計算用・整数） | `PIC 9(n)` | `COMP-3` | パック10進数。金額・数量の計算に使用 |
| 数字項目（計算用・小数） | `PIC 9(n)V9(m)` | `COMP-3` | 単価・利率等の小数を含む計算 |
| 符号付き数字（計算用） | `PIC S9(n)` | `COMP-3` | 損益・差額等の符号付き計算 |
| 2進数項目（添字・カウンタ） | `PIC S9(4)` または `PIC S9(9)` | `COMP` | テーブル添字・ループカウンタ |
| 論理フラグ | `PIC X(1)` | （省略） | `'Y'`/`'N'` で管理 |

**禁止事項：**

- 浮動小数点（`COMP-1`・`COMP-2`）は使用禁止とする。金額計算の精度が保証されないため
- `COMP-4` は使用禁止とする（`COMP` を使用すること）
- `PIC 9(n)` に `COMP-3` を指定せずに計算に使用することを禁止する（パフォーマンス低下のため）

### 5.3 FILE SECTIONのFD定義規則

FD定義には以下の句を必ず記述すること。

```
 FILE SECTION.
 FD  YAKJIN
     RECORDING MODE IS F
     BLOCK CONTAINS 0 RECORDS
     RECORD CONTAINS 200 CHARACTERS
     LABEL RECORDS ARE STANDARD.
 01  YAKJIN-RECORD.
     05  YAKJIN-CUST-CODE      PIC X(7).
     05  YAKJIN-EXEC-NO        PIC X(10).
     05  YAKJIN-EXEC-DATE      PIC 9(8).
     05  YAKJIN-SETTL-DATE     PIC 9(8).
     05  YAKJIN-STK-CODE       PIC X(6).
     05  YAKJIN-BUYSELL-KBN    PIC X(1).
         88  YAKJIN-BUY                  VALUE '1'.
         88  YAKJIN-SELL                 VALUE '2'.
     05  YAKJIN-TRADE-KBN      PIC X(1).
     05  YAKJIN-EXEC-QTY       PIC 9(7)    COMP-3.
     05  YAKJIN-EXEC-PRICE     PIC 9(7)V99 COMP-3.
     05  YAKJIN-EXEC-AMT       PIC 9(12)   COMP-3.
     05  YAKJIN-FEE-AMT        PIC 9(9)    COMP-3.
     05  YAKJIN-TAX-AMT        PIC 9(6)    COMP-3.
     05  YAKJIN-SETTL-AMT      PIC S9(12)  COMP-3.
     05  YAKJIN-STATUS         PIC X(1).
     05  YAKJIN-FEE-CALC-FLG   PIC X(1).
     05  YAKJIN-MARKET-KBN     PIC X(1).
     05  YAKJIN-ACCT-KBN       PIC X(1).
     05  YAKJIN-ORDER-NO       PIC X(10).
     05  YAKJIN-STAFF-CODE     PIC X(5).
     05  YAKJIN-BRANCH-CODE    PIC X(3).
     05  YAKJIN-INPUT-DTTM     PIC 9(14).
     05  YAKJIN-UPDATE-DTTM    PIC 9(14).
     05  YAKJIN-CANCEL-RSN     PIC X(2).
     05  YAKJIN-ORG-EXEC-NO    PIC X(10).
     05  YAKJIN-FILLER         PIC X(42).
```

- `BLOCK CONTAINS 0 RECORDS` を指定し、ブロック長はJCLのDCBパラメータに委ねること
- `LABEL RECORDS ARE STANDARD` を指定すること
- フィールド定義はファイル設計書（LD）のレコードレイアウトと完全に一致させること
- 頻繁に参照するコード項目には88レベルの条件名を定義すること

### 5.4 WORKING-STORAGE SECTIONの構成

WORKING-STORAGE SECTIONは以下の順序で記述すること。

```
 WORKING-STORAGE SECTION.
*
*=============================================================
*  定数定義
*=============================================================
 01  DC-CONSTANTS.
     05  DC-MAX-ERROR-CNT      PIC S9(4) COMP   VALUE 100.
     05  DC-COMMIT-UNIT        PIC S9(4) COMP   VALUE 1000.
     05  DC-BUYSELL-BUY        PIC X(1)         VALUE '1'.
     05  DC-BUYSELL-SELL       PIC X(1)         VALUE '2'.
     05  DC-STATUS-NORMAL      PIC X(2)         VALUE '00'.
     05  DC-STATUS-EOF         PIC X(2)         VALUE '10'.
     05  DC-PGM-ID             PIC X(7)         VALUE 'SECB010'.
*
*=============================================================
*  FILE STATUS 変数
*=============================================================
 01  WS-FILE-STATUS.
     05  WS-YAKJIN-STATUS      PIC X(2).
     05  WS-CUSTBAL-STATUS     PIC X(2).
     05  WS-BALKOUT-STATUS     PIC X(2).
     05  WS-BALKERR-STATUS     PIC X(2).
*
*=============================================================
*  EOF フラグ
*=============================================================
 01  WS-EOF-FLAGS.
     05  WS-YAKJIN-EOF         PIC X(1)  VALUE 'N'.
         88  YAKJIN-EOF                  VALUE 'Y'.
         88  YAKJIN-NOT-EOF              VALUE 'N'.
     05  WS-CUSTBAL-EOF        PIC X(1)  VALUE 'N'.
         88  CUSTBAL-EOF                 VALUE 'Y'.
         88  CUSTBAL-NOT-EOF             VALUE 'N'.
*
*=============================================================
*  処理日付・カウンタ
*=============================================================
 01  WS-PROCESS-INFO.
     05  WS-TODAY-DATE         PIC 9(8).
     05  WS-NORMAL-CNT         PIC S9(9) COMP-3 VALUE 0.
     05  WS-ERROR-CNT          PIC S9(9) COMP-3 VALUE 0.
     05  WS-WARN-CNT           PIC S9(9) COMP-3 VALUE 0.
     05  WS-COMMIT-CNT         PIC S9(9) COMP-3 VALUE 0.
     05  WS-RETURN-CODE        PIC S9(4) COMP   VALUE 0.
*
*=============================================================
*  作業域（計算用）
*=============================================================
 01  WS-WORK-AREA.
     05  WS-CUST-CODE          PIC X(7).
     05  WS-STK-CODE           PIC X(6).
     05  WS-HOLD-QTY           PIC S9(9)    COMP-3 VALUE 0.
     05  WS-BUY-QTY            PIC S9(9)    COMP-3 VALUE 0.
     05  WS-SELL-QTY           PIC S9(9)    COMP-3 VALUE 0.
     05  WS-EXEC-PRICE         PIC S9(9)V99 COMP-3 VALUE 0.
     05  WS-EXEC-AMT           PIC S9(12)   COMP-3 VALUE 0.
     05  WS-NEW-UNIT-PRICE     PIC S9(9)V99 COMP-3 VALUE 0.
     05  WS-TAX-AMT            PIC S9(9)    COMP-3 VALUE 0.
*
*=============================================================
*  エラーメッセージ作業域
*=============================================================
 01  WS-ERROR-MSG.
     05  WS-ERR-DTTM           PIC 9(14).
     05  FILLER                PIC X(1)  VALUE SPACE.
     05  WS-ERR-PGMID          PIC X(7).
     05  FILLER                PIC X(1)  VALUE SPACE.
     05  WS-ERR-CODE           PIC X(4).
     05  FILLER                PIC X(1)  VALUE SPACE.
     05  WS-ERR-TEXT           PIC X(60).
*
*=============================================================
*  DB2 SQLCA（DB2使用プログラムのみ）
*=============================================================
     EXEC SQL INCLUDE SQLCA END-EXEC.
```

### 5.5 テーブル（配列）の定義

メモリ上に展開するマスタテーブルは以下の形式で定義すること。

```
 01  TB-STK-MST-TABLE.
     05  TB-STK-MST-CNT        PIC S9(4) COMP VALUE 0.
     05  TB-STK-MST            OCCURS 10000 TIMES
                               INDEXED BY TB-STK-IDX.
         10  TB-STK-CODE       PIC X(6).
         10  TB-STK-NAME       PIC X(40).
         10  TB-STK-MARKET-KBN PIC X(1).
         10  TB-STK-UNIT-QTY   PIC S9(9) COMP-3.
```

- `OCCURS`句には最大件数を明示すること
- `INDEXED BY`句を使用してインデックスを定義すること
- テーブルの件数管理用カウンタを同一グループ内に定義すること
- 1プログラムのWORKING-STORAGE SECTIONは1MB以内に収めること（`SEC-BAT-SD-001` 第7章 7.3節に従う）
---

## 6. PROCEDURE DIVISION コーディング規則

### 6.1 構造化プログラミングの原則

- `GOTO`文の使用は原則禁止とする
  - 例外：異常終了処理への分岐（`GOTO 9900-ABEND-PROCESS`）のみ許可する
- `PERFORM`文を使用して処理を構造化すること
- 1つの段落の処理は画面1ページ（約50行）以内に収めること
- 段落の末尾には `EXIT.` を記述すること

### 6.2 PERFORM文の使用規則

```
*  単純呼び出し
     PERFORM 1000-INIT.

*  条件付きループ（UNTIL）
     PERFORM 4000-MAIN-LOOP
         UNTIL CUSTBAL-EOF.

*  回数指定ループ（TIMES）
     PERFORM 3100-READ-STK-MST
         TB-STK-MST-CNT TIMES.
```

### 6.3 IF文の使用規則

```
*  基本形式（END-IFを必ず記述すること）
     IF WS-HOLD-QTY < 0
         PERFORM 7100-WRITE-BALKERR
     ELSE
         PERFORM 7000-WRITE-BALKOUT
     END-IF.

*  条件名（88レベル）を使用した記述（推奨）
     IF YAKJIN-BUY
         ADD YAKJIN-EXEC-QTY TO WS-BUY-QTY
     ELSE
         ADD YAKJIN-EXEC-QTY TO WS-SELL-QTY
     END-IF.
```

- `END-IF` を必ず記述すること（省略形の `.` による終了は禁止）
- ネストは3階層以内とすること。それ以上の場合は段落に分割すること
- 条件名（88レベル）を積極的に使用して可読性を高めること

### 6.4 EVALUATE文の使用規則

複数条件の分岐には `IF` のネストではなく `EVALUATE` を使用すること。

```
     EVALUATE YAKJIN-BUYSELL-KBN
         WHEN '1'
             ADD YAKJIN-EXEC-QTY TO WS-BUY-QTY
         WHEN '2'
             ADD YAKJIN-EXEC-QTY TO WS-SELL-QTY
         WHEN OTHER
             MOVE 'E101' TO WS-ERR-CODE
             MOVE 'INVALID BUYSELL-KBN' TO WS-ERR-TEXT
             PERFORM 9200-FILE-ERROR
     END-EVALUATE.
```

- `END-EVALUATE` を必ず記述すること
- `WHEN OTHER` を必ず記述し、想定外の値に対する処理を定義すること

### 6.5 数値計算の規則

#### 6.5.1 COMPUTE文の使用

計算式には `COMPUTE` 文を使用すること。複数の演算を1行で記述できる場合は `COMPUTE` を優先すること。

```
*  残高計算
     COMPUTE WS-HOLD-QTY =
         CUSTBAL-HOLD-QTY + WS-BUY-QTY - WS-SELL-QTY.

*  金額計算（ON SIZE ERRORを必ず指定すること）
     COMPUTE WS-EXEC-AMT ROUNDED =
         YAKJIN-EXEC-QTY * YAKJIN-EXEC-PRICE
         ON SIZE ERROR
             MOVE 'E901' TO WS-ERR-CODE
             MOVE 'SIZE ERROR IN EXEC-AMT CALC' TO WS-ERR-TEXT
             PERFORM 9900-ABEND-PROCESS
     END-COMPUTE.
```

#### 6.5.2 金額計算の規則

- 金額計算には必ず `COMP-3`（パック10進数）を使用すること
- 乗算・除算には必ず `ON SIZE ERROR` を指定すること
- 除算には `ROUNDED` 句を指定し、端数処理を明示すること
- 浮動小数点（`COMP-1`・`COMP-2`）は使用禁止とする

#### 6.5.3 取得単価計算（総平均法）の規則

取得単価の再計算は総平均法に従い、以下の方式で行うこと。

```
*  総平均法による取得単価の再計算
*  新規買付の場合は買付単価をそのまま取得単価とする
     IF CUSTBAL-HOLD-QTY = 0
         MOVE YAKJIN-EXEC-PRICE TO WS-NEW-UNIT-PRICE
     ELSE
         COMPUTE WS-NEW-UNIT-PRICE ROUNDED =
             (CUSTBAL-EXEC-AMT + YAKJIN-EXEC-AMT) /
             (CUSTBAL-HOLD-QTY + YAKJIN-EXEC-QTY)
             ON SIZE ERROR
                 MOVE 'E901' TO WS-ERR-CODE
                 MOVE 'SIZE ERROR IN UNIT-PRICE CALC' TO WS-ERR-TEXT
                 PERFORM 9900-ABEND-PROCESS
         END-COMPUTE
     END-IF.
```

#### 6.5.4 消費税計算の規則

消費税計算は以下の方式に従うこと（消費税率3%、1990年当時）。

```
*  消費税計算（円未満切り捨て）
     COMPUTE WS-TAX-WORK ROUNDED =
         WS-FEE-AMT * 0.03
         ON SIZE ERROR
             MOVE 'E901' TO WS-ERR-CODE
             PERFORM 9900-ABEND-PROCESS
     END-COMPUTE.
*  小数点以下切り捨て（整数部のみ使用）
     MOVE FUNCTION INTEGER(WS-TAX-WORK) TO WS-TAX-AMT.
```

### 6.6 ファイル操作の規則

#### 6.6.1 OPEN文

```
 2000-OPEN-FILES SECTION.
*---------------------------------------------------------------
*  ファイルオープン処理
*---------------------------------------------------------------
     OPEN INPUT YAKJIN.
     IF WS-YAKJIN-STATUS NOT = DC-STATUS-NORMAL
         MOVE 'E001' TO WS-ERR-CODE
         MOVE 'YAKJIN OPEN ERROR' TO WS-ERR-TEXT
         PERFORM 9200-FILE-ERROR
     END-IF.

     OPEN INPUT CUSTBAL.
     IF WS-CUSTBAL-STATUS NOT = DC-STATUS-NORMAL
         MOVE 'E002' TO WS-ERR-CODE
         MOVE 'CUSTBAL OPEN ERROR' TO WS-ERR-TEXT
         PERFORM 9200-FILE-ERROR
     END-IF.

     OPEN OUTPUT BALKOUT.
     IF WS-BALKOUT-STATUS NOT = DC-STATUS-NORMAL
         MOVE 'E003' TO WS-ERR-CODE
         MOVE 'BALKOUT OPEN ERROR' TO WS-ERR-TEXT
         PERFORM 9200-FILE-ERROR
     END-IF.

     OPEN OUTPUT BALKERR.
     IF WS-BALKERR-STATUS NOT = DC-STATUS-NORMAL
         MOVE 'E004' TO WS-ERR-CODE
         MOVE 'BALKERR OPEN ERROR' TO WS-ERR-TEXT
         PERFORM 9200-FILE-ERROR
     END-IF.

     EXIT.
```

- ファイルは1ファイルずつ `OPEN` し、`OPEN` 直後に `FILE STATUS` を確認すること
- `OPEN` エラー時は即座にエラー処理段落を呼び出すこと

#### 6.6.2 READ文

```
 4100-READ-CUSTBAL SECTION.
*---------------------------------------------------------------
*  前日残高ファイル READ
*---------------------------------------------------------------
     READ CUSTBAL
         AT END
             SET CUSTBAL-EOF TO TRUE
     END-READ.

     IF WS-CUSTBAL-STATUS NOT = DC-STATUS-NORMAL
     AND WS-CUSTBAL-STATUS NOT = DC-STATUS-EOF
         MOVE 'E007' TO WS-ERR-CODE
         MOVE 'CUSTBAL READ ERROR' TO WS-ERR-TEXT
         PERFORM 9200-FILE-ERROR
     END-IF.

     EXIT.
```

- `READ` 後は必ず `FILE STATUS` を確認すること
- `AT END` 句でEOFを検出し、EOFフラグを設定すること
- `END-READ` を必ず記述すること

#### 6.6.3 WRITE文

```
 7000-WRITE-BALKOUT SECTION.
*---------------------------------------------------------------
*  当日残高確定ファイル WRITE
*---------------------------------------------------------------
     WRITE BALKOUT-RECORD.
     IF WS-BALKOUT-STATUS NOT = DC-STATUS-NORMAL
         MOVE 'E011' TO WS-ERR-CODE
         MOVE 'BALKOUT WRITE ERROR' TO WS-ERR-TEXT
         PERFORM 9200-FILE-ERROR
     END-IF.

     ADD 1 TO WS-NORMAL-CNT.

     EXIT.
```

- `WRITE` 後は必ず `FILE STATUS` を確認すること

#### 6.6.4 CLOSE文

```
 8000-CLOSE-FILES SECTION.
*---------------------------------------------------------------
*  ファイルクローズ処理
*  異常終了時も含め、オープンしたすべてのファイルをクローズする
*---------------------------------------------------------------
     CLOSE YAKJIN.
     CLOSE CUSTBAL.
     CLOSE BALKOUT.
     CLOSE BALKERR.

     EXIT.
```

- 異常終了時も含め、オープンしたすべてのファイルを必ずクローズすること
- `CLOSE` 後の `FILE STATUS` 確認は省略可とする（異常終了処理中のため）

### 6.7 DB2アクセスの規則

#### 6.7.1 埋め込みSQLの記述形式

```
     EXEC SQL
         SELECT CUST-NAME
               ,CUST-TYPE
               ,CUST-ACCT-KBN
         INTO  :WS-CUST-NAME
               ,:WS-CUST-TYPE
               ,:WS-CUST-ACCT-KBN
         FROM  T_CUST_MST
         WHERE CUST-CODE = :WS-CUST-CODE
     END-EXEC.

     IF SQLCODE NOT = 0
         PERFORM 9100-DB-ERROR
     END-IF.
```

- `EXEC SQL` と `END-EXEC` はB領域（カラム12以降）から記述すること
- SQL実行後は必ず `SQLCODE` を確認すること
  - `SQLCODE = 0`：正常終了
  - `SQLCODE = +100`：NOT FOUND（データなし）
  - `SQLCODE < 0`：エラー
- `SQLCODE < 0` の場合は共通DBエラー処理段落（`9100-DB-ERROR`）を呼び出すこと
- ホスト変数名はCOBOL変数名の先頭にコロン（`:`）を付けること

#### 6.7.2 COMMIT・ROLLBACKの規則

```
*  1,000件処理ごとにCOMMITを発行する
     ADD 1 TO WS-COMMIT-CNT.
     IF WS-COMMIT-CNT >= DC-COMMIT-UNIT
         EXEC SQL COMMIT END-EXEC
         IF SQLCODE NOT = 0
             PERFORM 9100-DB-ERROR
         END-IF
         MOVE 0 TO WS-COMMIT-CNT
     END-IF.
```

- COMMITは1,000件処理ごとに発行すること（`SEC-BAT-SD-001` 第4章 4.4節に従う）
- 致命的エラー発生時はROLLBACKを発行してから処理を中断すること

### 6.8 エラー処理の規則

#### 6.8.1 共通エラー処理段落の構成

```
 9100-DB-ERROR SECTION.
*---------------------------------------------------------------
*  DB2エラー処理（共通）
*  SQLCODE < 0 の場合に呼び出す
*---------------------------------------------------------------
     MOVE DC-PGM-ID TO WS-ERR-PGMID.
     MOVE 'E300'    TO WS-ERR-CODE.
*
*  エラーログ出力
     PERFORM 9500-WRITE-ERROR-LOG.
*
*  WTOによるオペレータ通知
     PERFORM 9600-WTO-NOTIFY.
*
*  ROLLBACKして処理中断
     EXEC SQL ROLLBACK END-EXEC.
     MOVE 12 TO WS-RETURN-CODE.
     GOTO 9900-ABEND-PROCESS.

     EXIT.

 9200-FILE-ERROR SECTION.
*---------------------------------------------------------------
*  ファイルエラー処理（共通）
*  FILE STATUS が '00' 以外の場合に呼び出す
*---------------------------------------------------------------
     MOVE DC-PGM-ID TO WS-ERR-PGMID.
*
*  エラーログ出力
     PERFORM 9500-WRITE-ERROR-LOG.
*
*  WTOによるオペレータ通知
     PERFORM 9600-WTO-NOTIFY.
*
*  全ファイルクローズして処理中断
     PERFORM 8000-CLOSE-FILES.
     MOVE 12 TO WS-RETURN-CODE.
     GOTO 9900-ABEND-PROCESS.

     EXIT.
```

#### 6.8.2 エラーログ出力段落

```
 9500-WRITE-ERROR-LOG SECTION.
*---------------------------------------------------------------
*  エラーログ書出し処理
*  エラーログファイル（ERRLOG）にエラー情報を追記する
*  ログ形式：[処理日時] [プログラムID] [エラーコード] [エラー内容]
*---------------------------------------------------------------
     MOVE FUNCTION CURRENT-DATE(1:14) TO WS-ERR-DTTM.
     WRITE ERRLOG-RECORD FROM WS-ERROR-MSG.

     EXIT.
```

#### 6.8.3 WTOオペレータ通知段落

```
 9600-WTO-NOTIFY SECTION.
*---------------------------------------------------------------
*  WTOによるオペレータ通知処理
*  復帰コード8以上の場合にコンソールへメッセージを出力する
*  メッセージ形式：SECB[ID] [重要度] RC=[復帰コード] [エラーコード] [内容]
*---------------------------------------------------------------
     IF WS-RETURN-CODE >= 12
         DISPLAY 'SECB010 ABEND RC=12 ' WS-ERR-CODE
                 ' ' WS-ERR-TEXT
         UPON CONSOLE
     ELSE
         DISPLAY 'SECB010 ERROR RC=08 ' WS-ERR-CODE
                 ' ' WS-ERR-TEXT
         UPON CONSOLE
     END-IF.

     EXIT.
```

- `DISPLAY ... UPON CONSOLE` を使用してオペレータコンソールへ出力すること
- メッセージ形式は `SEC-BAT-SD-001` 第5章 5.4節のオペレータ通知方式に従うこと

#### 6.8.4 異常終了処理段落

```
 9900-ABEND-PROCESS SECTION.
*---------------------------------------------------------------
*  異常終了処理
*  復帰コードを設定してプログラムを終了する
*---------------------------------------------------------------
     MOVE WS-RETURN-CODE TO RETURN-CODE.
     STOP RUN.

     EXIT.
```

- `RETURN-CODE` 特殊レジスタに復帰コードを設定してから `STOP RUN` すること
- 復帰コードは `DOC-TERM-001` の「復帰コード定義」に従うこと

### 6.9 終了処理の規則

```
 9000-END-PROCESS SECTION.
*---------------------------------------------------------------
*  終了処理
*  エラー件数に応じて復帰コードを設定する
*---------------------------------------------------------------
     IF WS-ERROR-CNT > 0
         MOVE 8 TO WS-RETURN-CODE
     ELSE
         MOVE 0 TO WS-RETURN-CODE
     END-IF.
*
*  処理結果ログ出力
     PERFORM 7900-WRITE-RESULT-LOG.
*
*  復帰コード設定・終了
     MOVE WS-RETURN-CODE TO RETURN-CODE.
     STOP RUN.

     EXIT.
```

---

## 7. コメントの記述規則

### 7.1 プログラムヘッダーコメント

プログラム先頭（IDENTIFICATION DIVISION直後）に以下のヘッダーコメントを必ず記述すること（3.2節参照）。

記載必須項目：
- プログラム名・プログラムID
- 作成日・作成者・所属部署
- 対応機能設計書ID・対応ジョブID
- 処理概要（3〜5行程度）
- 変更履歴

### 7.2 SECTION・段落のコメント

各SECTIONおよび主要な段落の直前に、処理内容を説明するコメントを記述すること。

```
 5000-UPDATE-BALANCE SECTION.
*---------------------------------------------------------------
*  有価証券残高更新処理
*  前日残高に買付数量を加算し、売付数量を減算する。
*  更新後残高がマイナスの場合はエラーファイルに書き出す。
*  対応機能設計書：SEC-BAT-FD-001 ステップ5
*---------------------------------------------------------------
```

コメント区切り線は `*` と `-` を使用した67文字の線（カラム7〜73）とすること。

### 7.3 処理内コメント

処理の意図が分かりにくい箇所には、処理内コメントを記述すること。特に以下の場合は必ずコメントを記述すること。

- 業務ルールに基づく判定条件
- 計算式の意味・根拠
- 対応する機能設計書のステップ番号

```
*  ケース2：残高更新ワークのみ存在（新規買付）
*  前日残高ゼロとして、買付数量を当日残高として書き出す
*  対応機能設計書：SEC-BAT-FD-001 ステップ5 ケース2
     IF CUSTBAL-HOLD-QTY = 0
         MOVE YAKJIN-EXEC-PRICE TO WS-NEW-UNIT-PRICE
     ...
```

### 7.4 変更履歴コメント

プログラムを変更した場合は、IDENTIFICATION DIVISIONの変更履歴コメントに追記すること。

```
*  変更履歴：
*    1990/04/01  田中 一郎  初版作成
*    1990/06/15  田中 一郎  月末特殊処理を追加（SEC-BAT-FD-001 v1.1対応）
```

---

## 8. 禁止事項

以下の記述は本システムでは使用を禁止する。

| 禁止事項 | 理由 | 代替手段 |
|---------|-----|---------|
| `GOTO`文（異常終了処理への分岐を除く） | 処理の流れが追いにくくなるため | `PERFORM`文による構造化 |
| `ALTER`文 | 動的なGOTO変更は保守性を著しく損なうため | `EVALUATE`文による条件分岐 |
| `STOP literal`文 | オペレータへの不適切な介入を招くため | `DISPLAY ... UPON CONSOLE` によるWTO通知 |
| 浮動小数点（`COMP-1`・`COMP-2`） | 金額計算の精度が保証されないため | `COMP-3`（パック10進数） |
| `COMP-4` | 移植性の問題があるため | `COMP` を使用すること |
| `MOVE CORRESPONDING` | 対応関係が不明確になるため | 個別の`MOVE`文 |
| `STRING`・`UNSTRING`の多用 | 処理が複雑になるため | 必要最小限の使用に留める |
| 77レベルの多用 | 変数の管理が困難になるため | 01レベルのグループ項目に整理する |
| `END-IF`・`END-EVALUATE`・`END-READ`・`END-WRITE`・`END-COMPUTE`の省略 | 処理範囲が不明確になるため | 必ず明示的に記述すること |
| 英小文字の使用（コメント・リテラルを除く） | 可読性・保守性の統一のため | 英大文字のみ使用すること |

---

## 9. コンパイルオプション

本システムのCOBOLプログラムは以下のコンパイルオプションを標準とする。

| オプション | 設定値 | 説明 |
|---------|-------|-----|
| `RENT` | 指定 | 再入可能プログラムとしてコンパイルする |
| `RES` | 指定 | 再使用可能プログラムとしてコンパイルする |
| `APOST` | 指定 | 文字列リテラルの区切り文字にアポストロフィ（`'`）を使用する |
| `TRUNC(BIN)` | 指定 | `COMP`項目の切り捨てをバイナリ境界で行う |
| `NUMPROC(PFD)` | 指定 | パック10進数の処理を高速化する |
| `OPTIMIZE(FULL)` | 指定 | 最適化レベルをフルとする |
| `SSRANGE` | テスト時のみ指定 | 添字・インデックスの範囲チェックを行う（本番では外す） |
| `TEST` | テスト時のみ指定 | IBM Debug Tool用のデバッグ情報を生成する（本番では外す） |

標準コンパイルオプションはJCLのPARMパラメータで指定すること。

```
//COBOL   EXEC PGM=IGYCRCTL,
//             PARM='RENT,RES,APOST,TRUNC(BIN),NUMPROC(PFD),OPTIMIZE(FULL)'
```

---

## 10. テンプレート

### 10.1 プログラムテンプレート（バッチ処理標準形）

以下に、本システムの標準的なバッチプログラムのテンプレートを示す。新規プログラム作成時はこのテンプレートをベースとすること。

```
 IDENTIFICATION DIVISION.
 PROGRAM-ID.    SECB0XX.
*
*  プログラム名  ：[プログラム名]
*  プログラムID  ：SECB0XX
*  作成日        ：YYYY年MM月DD日
*  作成者        ：[担当者名]  [所属部署]
*  対応機能設計書：SEC-BAT-FD-XXX
*  対応ジョブID  ：NBAT0XX
*
*  処理概要：
*    [処理概要を3〜5行で記載する]
*
*  変更履歴：
*    YYYY/MM/DD  [担当者名]  初版作成
*
 ENVIRONMENT DIVISION.
 CONFIGURATION SECTION.
 SOURCE-COMPUTER. IBM-370.
 OBJECT-COMPUTER. IBM-370.
 INPUT-OUTPUT SECTION.
 FILE-CONTROL.
     SELECT [DDName]  ASSIGN TO [DDName]
                      FILE STATUS IS WS-[DDName]-STATUS.
*
 DATA DIVISION.
 FILE SECTION.
 FD  [DDName]
     RECORDING MODE IS F
     BLOCK CONTAINS 0 RECORDS
     RECORD CONTAINS [レコード長] CHARACTERS
     LABEL RECORDS ARE STANDARD.
 01  [DDName]-RECORD.
     05  [DDName]-[フィールド名]   PIC [型].
*
 WORKING-STORAGE SECTION.
*
*=============================================================
*  定数定義
*=============================================================
 01  DC-CONSTANTS.
     05  DC-PGM-ID             PIC X(7)         VALUE 'SECB0XX'.
     05  DC-STATUS-NORMAL      PIC X(2)         VALUE '00'.
     05  DC-STATUS-EOF         PIC X(2)         VALUE '10'.
*
*=============================================================
*  FILE STATUS 変数
*=============================================================
 01  WS-FILE-STATUS.
     05  WS-[DDName]-STATUS    PIC X(2).
*
*=============================================================
*  EOF フラグ
*=============================================================
 01  WS-EOF-FLAGS.
     05  WS-[DDName]-EOF       PIC X(1)  VALUE 'N'.
         88  [DDName]-EOF                VALUE 'Y'.
         88  [DDName]-NOT-EOF            VALUE 'N'.
*
*=============================================================
*  処理カウンタ
*=============================================================
 01  WS-PROCESS-INFO.
     05  WS-TODAY-DATE         PIC 9(8).
     05  WS-NORMAL-CNT         PIC S9(9) COMP-3 VALUE 0.
     05  WS-ERROR-CNT          PIC S9(9) COMP-3 VALUE 0.
     05  WS-RETURN-CODE        PIC S9(4) COMP   VALUE 0.
*
*=============================================================
*  エラーメッセージ作業域
*=============================================================
 01  WS-ERROR-MSG.
     05  WS-ERR-DTTM           PIC 9(14).
     05  FILLER                PIC X(1)  VALUE SPACE.
     05  WS-ERR-PGMID          PIC X(7).
     05  FILLER                PIC X(1)  VALUE SPACE.
     05  WS-ERR-CODE           PIC X(4).
     05  FILLER                PIC X(1)  VALUE SPACE.
     05  WS-ERR-TEXT           PIC X(60).
*
 PROCEDURE DIVISION.
*
 0000-MAIN-PROCESS SECTION.
*---------------------------------------------------------------
*  メイン処理
*---------------------------------------------------------------
     PERFORM 1000-INIT
     PERFORM 2000-OPEN-FILES
     PERFORM 4000-MAIN-LOOP
         UNTIL [DDName]-EOF
     PERFORM 8000-CLOSE-FILES
     PERFORM 9000-END-PROCESS
     STOP RUN.
*
 1000-INIT SECTION.
*---------------------------------------------------------------
*  初期化処理
*---------------------------------------------------------------
     MOVE 0 TO WS-NORMAL-CNT
                WS-ERROR-CNT
                WS-RETURN-CODE.
     EXIT.
*
 2000-OPEN-FILES SECTION.
*---------------------------------------------------------------
*  ファイルオープン処理
*---------------------------------------------------------------
     OPEN INPUT [DDName].
     IF WS-[DDName]-STATUS NOT = DC-STATUS-NORMAL
         MOVE 'E001' TO WS-ERR-CODE
         MOVE '[DDName] OPEN ERROR' TO WS-ERR-TEXT
         PERFORM 9200-FILE-ERROR
     END-IF.
     EXIT.
*
 4000-MAIN-LOOP SECTION.
*---------------------------------------------------------------
*  主処理ループ
*---------------------------------------------------------------
     PERFORM 4100-READ-[DDName].
     IF [DDName]-NOT-EOF
         PERFORM 5000-PROCESS-RECORD
     END-IF.
     EXIT.
*
 4100-READ-[DDName] SECTION.
*---------------------------------------------------------------
*  [DDName] READ
*---------------------------------------------------------------
     READ [DDName]
         AT END
             SET [DDName]-EOF TO TRUE
     END-READ.
     IF WS-[DDName]-STATUS NOT = DC-STATUS-NORMAL
     AND WS-[DDName]-STATUS NOT = DC-STATUS-EOF
         MOVE 'E007' TO WS-ERR-CODE
         MOVE '[DDName] READ ERROR' TO WS-ERR-TEXT
         PERFORM 9200-FILE-ERROR
     END-IF.
     EXIT.
*
 5000-PROCESS-RECORD SECTION.
*---------------------------------------------------------------
*  レコード処理
*---------------------------------------------------------------
     [処理を記述する]
     EXIT.
*
 8000-CLOSE-FILES SECTION.
*---------------------------------------------------------------
*  ファイルクローズ処理
*---------------------------------------------------------------
     CLOSE [DDName].
     EXIT.
*
 9000-END-PROCESS SECTION.
*---------------------------------------------------------------
*  終了処理
*---------------------------------------------------------------
     IF WS-ERROR-CNT > 0
         MOVE 8 TO WS-RETURN-CODE
     ELSE
         MOVE 0 TO WS-RETURN-CODE
     END-IF.
     MOVE WS-RETURN-CODE TO RETURN-CODE.
     STOP RUN.
     EXIT.
*
 9200-FILE-ERROR SECTION.
*---------------------------------------------------------------
*  ファイルエラー処理（共通）
*---------------------------------------------------------------
     MOVE DC-PGM-ID TO WS-ERR-PGMID.
     PERFORM 9500-WRITE-ERROR-LOG.
     PERFORM 9600-WTO-NOTIFY.
     PERFORM 8000-CLOSE-FILES.
     MOVE 12 TO WS-RETURN-CODE.
     GOTO 9900-ABEND-PROCESS.
     EXIT.
*
 9500-WRITE-ERROR-LOG SECTION.
*---------------------------------------------------------------
*  エラーログ書出し処理
*---------------------------------------------------------------
     MOVE FUNCTION CURRENT-DATE(1:14) TO WS-ERR-DTTM.
     DISPLAY WS-ERROR-MSG.
     EXIT.
*
 9600-WTO-NOTIFY SECTION.
*---------------------------------------------------------------
*  WTOオペレータ通知処理
*---------------------------------------------------------------
     DISPLAY DC-PGM-ID ' ABEND RC=12 '
             WS-ERR-CODE ' ' WS-ERR-TEXT
     UPON CONSOLE.
     EXIT.
*
 9900-ABEND-PROCESS SECTION.
*---------------------------------------------------------------
*  異常終了処理
*---------------------------------------------------------------
     MOVE WS-RETURN-CODE TO RETURN-CODE.
     STOP RUN.
     EXIT.
```

---

*以上*