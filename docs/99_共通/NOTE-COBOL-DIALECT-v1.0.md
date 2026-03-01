# COBOLの方言（Dialect）問題 メモ

| 項目 | 内容 |
|-----|------|
| ドキュメントID | NOTE-COBOL-DIALECT |
| ドキュメント名 | COBOLの方言問題 調査メモ |
| システム名 | 証券基幹システム |
| 作成日 | 1990年04月01日 |
| 作成者 | 田中 一郎　システム開発部 第一開発課 |
| 版数 | v1.0 |

## 改訂履歴

| 版数 | 改訂日 | 変更内容 | 変更者 |
|-----|-------|---------|-------|
| v1.0 | 1990年04月01日 | 初版作成 | 田中 一郎 |

---

## 1. 方言が生まれた背景

COBOLは1959年にCODASYLによって標準化されたが、各ベンダーが独自拡張を加えながら実装してきた。
ANSI/ISO標準規格は存在するものの、実際の現場ではコンパイラ固有の機能に依存したコードが大量に書かれている。

### COBOL標準規格の変遷

| 年 | 出来事 |
|----|-------|
| 1959 | COBOL-60 誕生（CODASYL） |
| 1968 | ANSI COBOL-68 初の標準化 |
| 1974 | ANSI COBOL-74 |
| 1985 | ANSI COBOL-85（構造化プログラミング強化） |
| 1985頃 | IBM VS COBOL II 登場（**本プロジェクトの環境**） |
| 1990 | **本プロジェクト開発時期**（各社方言が最も乖離した時代） |
| 2002 | COBOL 2002（OOP対応） |
| 2014 | COBOL 2014 |

---

## 2. 主要な方言の分類

```
COBOL標準
├── IBM系
│   ├── VS COBOL II          ← 本プロジェクト
│   ├── COBOL for MVS & VM
│   ├── Enterprise COBOL     ← 現在のIBM主力
│   └── ILE COBOL（AS/400）
├── Micro Focus系
│   ├── ACUCOBOL
│   ├── Net Express / Visual COBOL
│   └── COBOL Server（現在）
├── 富士通系
│   └── NetCOBOL
└── NEC系
    └── COBOL85
```

---

## 3. 具体的な方言の差異

### 3.1 ファイル操作の差異（最も問題になる箇所）

| 機能 | IBM VS COBOL II（本PJ） | Micro Focus COBOL | GnuCOBOL |
|------|------------------------|-------------------|----------|
| ファイル割り当て | `ASSIGN TO YAKJIN`（DDName） | `ASSIGN TO "yakjin.dat"` | `ASSIGN TO "yakjin.dat"` |
| VSAM KSDS | ネイティブサポート | エミュレーション | 非サポート |
| ブロック制御 | `BLOCK CONTAINS 0 RECORDS` | 無視される | 無視される |
| レコードモード | `RECORDING MODE IS F` | 非サポート | 非サポート |

**IBM MVS 方言（本プロジェクト）の記述例：**

```cobol
 FD  YAKJIN
     RECORDING MODE IS F          ← IBM固有
     BLOCK CONTAINS 0 RECORDS     ← IBM固有（JCLのDCBに委ねる）
     RECORD CONTAINS 200 CHARACTERS
     LABEL RECORDS ARE STANDARD.
```

**Micro Focus / GnuCOBOL での記述：**

```cobol
 FD  YAKJIN
     RECORD CONTAINS 200 CHARACTERS.
```

### 3.2 コンソール出力の差異

```cobol
*  IBM MVS 方言（本プロジェクト）
     DISPLAY 'SECB010 ABEND RC=12'
     UPON CONSOLE.              ← MVSオペレータコンソールへ出力

*  Micro Focus / GnuCOBOL
     DISPLAY 'SECB010 ABEND RC=12'.  ← 標準出力（UPON CONSOLEは無視）
```

### 3.3 数値型・内部表現の差異

```cobol
*  COMP-3（パック10進数）：IBM・富士通・NECで共通
     05  WS-EXEC-AMT   PIC S9(12)  COMP-3.

*  COMP（2進数）：バイト境界の扱いが異なる
     05  WS-RETURN-CODE  PIC S9(4)  COMP.
*  IBM: ハーフワード（2バイト）境界に整列
*  Micro Focus: 環境変数で制御が必要

*  COMP-5（ネイティブバイナリ）：IBM固有
     05  WS-INDEX  PIC S9(9)  COMP-5.  ← Micro Focusでは別の意味
```

### 3.4 文字コードの差異（最も深刻）

```
IBM MVS:    EBCDIC（IBM日本語）
  '0' = X'F0'  'A' = X'C1'  ' ' = X'40'

Micro Focus / GnuCOBOL（Windows/Linux）:
  ASCII / UTF-8
  '0' = X'30'  'A' = X'41'  ' ' = X'20'
```

> **注意：** 本プロジェクトの約定ファイル（YAKJIN）・残高ファイル（CUSTBAL）等は
> すべて EBCDIC で格納されている（SEC-BAT-LD-001 参照）。
> Linux/Windows 環境に移植する際は文字コード変換が必要。

### 3.5 COPY文・コピーブックの差異

```cobol
*  IBM MVS（本プロジェクト）
     COPY YAKJINR.              ← PDS（パーティションデータセット）から取得
                                   ライブラリはJCLのSYSLIBで指定

*  Micro Focus / GnuCOBOL
     COPY "YAKJINR.cpy".        ← ファイルシステムのパスで指定
```

### 3.6 PERFORM文の動作差異（歴史的な罠）

```cobol
*  COBOL-74以前の書き方（1990年当時に混在していた）
     PERFORM 4000-MAIN-LOOP THRU 4000-EXIT
         UNTIL CUSTBAL-EOF.

*  COBOL-85以降の構造化記述（本プロジェクトの規約）
     PERFORM 4000-MAIN-LOOP
         UNTIL CUSTBAL-EOF.
```

> **注意：** `THRU` を使った記述は段落の物理的な並び順に依存するため、
> コンパイラによって動作が異なることがある。
> 本プロジェクトでは `THRU` の使用を禁止している（DOC-RULE-CB-v1.0 第8章 参照）。

---

## 4. 本プロジェクト（IBM VS COBOL II）固有の方言一覧

本プロジェクトのコーディング規約（DOC-RULE-CB-v1.0）で採用している IBM 固有の記述：

| 規約の記述 | 方言の根拠 | 他環境への影響 |
|-----------|-----------|-------------|
| `SOURCE-COMPUTER. IBM-370.` | IBM メインフレーム固有 | 他環境では削除または変更 |
| `OBJECT-COMPUTER. IBM-370.` | IBM メインフレーム固有 | 他環境では削除または変更 |
| `RECORDING MODE IS F` | IBM固有句（ANSI標準外） | Micro Focus/GnuCOBOLでコンパイルエラー |
| `BLOCK CONTAINS 0 RECORDS` | IBM固有（JCL DCBに委ねる） | 移行先では削除または変換 |
| `LABEL RECORDS ARE STANDARD` | COBOL-85以降は廃止予定 | 警告が出る場合あり |
| `DISPLAY ... UPON CONSOLE` | MVSオペレータコンソール出力 | 標準出力への変換が必要 |
| `EXEC SQL INCLUDE SQLCA` | IBM DB2固有の埋め込みSQL | PostgreSQL移行時は変換必要 |
| `COMP-3` | パック10進数（IBM系標準） | バイト表現は互換だが注意 |
| `RETURN-CODE` 特殊レジスタ | IBM固有 | GnuCOBOLでは `STOP RUN RETURNING` |
| VSAM KSDS 直接アクセス | IBM固有ファイル構造 | RDBへの変換が必要 |

---

## 5. 開発時に実際に問題になるシナリオ

### シナリオ1：開発環境と本番環境の差異

- 開発者が PC 上の Micro Focus COBOL でテストし、本番の MVS に持ち込んだら動作が異なる
- 特に `COMP` のバイト境界整列の差異でデータ化けが発生することがある

### シナリオ2：他社システムとのデータ連携

- 本プロジェクトの約定ファイル（YAKJIN）は EBCDIC で受け渡されるが、
  取引システム側が富士通製だった場合、**EBCDIC の文字コード表が微妙に異なる**
  （特に半角カナ・特殊文字）ことがある

### シナリオ3：コンパイラバージョンアップ時の非互換

- VS COBOL II から COBOL for MVS への移行時に、`TRUNC` オプションのデフォルト値が変わり、
  `COMP-3` の数値切り捨て動作が変わって金額計算に誤差が出た事例がある
- これが本プロジェクトの DOC-RULE-CB-v1.0「9. コンパイルオプション」で
  コンパイルオプションを明示的に規定している理由

### シナリオ4：将来のモダナイゼーション時の移行コスト

```
現行環境（IBM MVS/ESA）
  ↓ 方言差異が障壁
移行先候補
  ├── Linux + GnuCOBOL + PostgreSQL
  ├── z/OS モダナイズ（Enterprise COBOL 6.x）
  └── クラウド移行（Micro Focus COBOL + Amazon RDS）
```

---

## 6. 方言問題への対処法

### 6.1 コンパイラ指令による互換性制御

```cobol
*  IBM Enterprise COBOL での互換モード指定（JCLのPARMで指定）
*  //COBOL EXEC PGM=IGYCRCTL,PARM='RENT,APOST,TRUNC(BIN)'

*  Micro Focus での互換モード指定
$SET DIALECT"OSVS"              ← IBM OS/VS COBOL互換モード
$SET SOURCEFORMAT"FIXED"        ← 固定形式（カラム7〜72）
```

### 6.2 条件コンパイルによる方言吸収

```cobol
*  方言差異を条件コンパイルで吸収するパターン
>>IF DIALECT = "IBM"
     DISPLAY 'ERROR' UPON CONSOLE
>>ELSE
     DISPLAY 'ERROR'
>>END-IF
```

### 6.3 抽象化レイヤーの導入

```cobol
*  ファイル操作を共通サブルーチンに集約する（移植性向上）
     CALL 'FILEOPEN' USING WS-FILE-NAME
                           WS-OPEN-MODE
                           WS-FILE-STATUS
```

---

## 7. まとめ

本プロジェクト（SECB010 等）は **IBM VS COBOL II / MVS** 固有の方言を多用しており、
特に以下の3点が他環境への移植時の主要障壁となる：

1. **`RECORDING MODE`・`BLOCK CONTAINS`** などのIBM固有FD句
2. **VSAM KSDS** への直接アクセス（CUSTBAL、STKMST 等）
3. **EBCDIC** 文字コードと **`COMP-3`** のバイト表現

1990年代に書かれたこのようなコードが現在も多くの金融機関で稼働しており、
モダナイゼーション時の「方言問題」は今日でも現役の課題である。

---

## 関連ドキュメント

| ドキュメントID | ドキュメント名 | 関連種別 |
|-------------|-------------|---------|
| DOC-RULE-CB-v1.0 | COBOLコーディング規約書 | 本プロジェクトの方言規定 |
| SEC-BAT-SD-001 | システム方式設計書 | コンパイラ・実行環境の規定 |
| SEC-BAT-LD-001 | 約定ファイル ファイル設計書 | EBCDIC文字コードの規定 |

---

*以上*