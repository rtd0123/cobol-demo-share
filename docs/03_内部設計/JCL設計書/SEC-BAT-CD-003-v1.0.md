# 夜間バッチ JCL設計書

| 項目 | 内容 |
|-----|------|
| ドキュメントID | SEC-BAT-CD-003 |
| ドキュメント名 | 夜間バッチ JCL設計書（NBAT030 手数料計算処理） |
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

### 1.1 JCL概要

| 項目 | 内容 |
|-----|------|
| JCLメンバ名 | NBAT030 |
| ジョブID | NBAT030 |
| ジョブ名 | 手数料計算処理 |
| 実行プログラム | SECB030 |
| 参照ジョブ設計書 | SEC-BAT-JD-001-02（第6章 NBAT030詳細） |
| 参照機能設計書 | SEC-BAT-FD-003（手数料計算処理 機能設計書） |
| 実行環境 | IBM 3090-600J / MVS/ESA v4.2 / JES2 |
| 格納ライブラリ | SEC.NBAT.JCLLIB |

### 1.2 ジョブ構成

| ステップ名 | 実行PGM | 処理概要 | 実行条件 |
|---------|--------|---------|---------|
| STEP010 | SORT | 約定ファイル ソート（顧客コード・約定番号順、手数料計算未済の確定約定のみ抽出） | 無条件 |
| STEP020 | SECB030 | 手数料計算処理メイン | STEP010 正常終了時 |
| STEP030 | IEBGENER | 手数料計算結果ファイルを本番DSNへコピー | STEP020 RC≦8時 |
| STEP040 | IEBGENER | 手数料集計ファイルを本番DSNへコピー | STEP020 RC≦8時 |
| STEP050 | IEFBR14 | 異常終了時ダミーステップ（SECB030 ABEND時） | STEP020 RC=16時 |

---

## 第2章 JOB文

### 2.1 JOB文パラメータ

```jcl
//NBAT030  JOB (SECACCT,0030),'COMMISSION CALC',
//             CLASS=B,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=SECOPER,
//             TIME=(60,0),
//             REGION=16M
```

| パラメータ | 値 | 説明 |
|---------|---|-----|
| アカウント | (SECACCT,0030) | 会計コード：証券基幹システム、コスト番号：0030（夜間バッチ） |
| ジョブ名称 | 'COMMISSION CALC' | JES2ジョブログ表示名 |
| CLASS | B | バッチジョブクラス（夜間バッチ専用クラス） |
| MSGCLASS | X | ジョブログ出力先（JES2スプール保持） |
| MSGLEVEL | (1,1) | JCL全文・全メッセージを出力 |
| NOTIFY | SECOPER | 完了通知先ユーザID（システム運用部オペレータ） |
| TIME | (60,0) | CPU時間上限：60分（超過時ABEND） |
| REGION | 16M | 仮想記憶域上限：16MB |

---

## 第3章 ステップ詳細

### 3.1 STEP010：約定ファイル ソート

#### 目的

約定情報ファイル（YAKJIN）から手数料計算未済の確定約定レコードを抽出し、顧客コード・約定番号順にソートして手数料計算対象約定ファイル（COMMST）を作成する。

#### JCL

```jcl
//STEP010  EXEC PGM=SORT,REGION=4M,
//             PARM='CORE=MAX'
//STEPLIB  DD  DSN=SYS1.SORTLIB,DISP=SHR
//SYSOUT   DD  SYSOUT=X
//SORTWK01 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTWK02 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTWK03 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTIN   DD  DSN=SEC.NBAT.YAKJIN.D&PROCDT,
//             DISP=SHR
//SORTOUT  DD  DSN=&&COMMST,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//SYSIN    DD  *
  SORT FIELDS=(1,7,CH,A,8,10,CH,A),
       EQUALS
  INCLUDE COND=(40,1,CH,EQ,C'1',AND,
                97,1,CH,EQ,C'0')
/*
```

#### SORTパラメータ説明

| パラメータ | 内容 |
|---------|-----|
| SORT FIELDS | 顧客コード（1-7バイト、昇順）、約定番号（8-17バイト、昇順）でソート |
| INCLUDE COND | 約定状況（40バイト目）='1'（確定）かつ手数料計算済みフラグ（97バイト目）='0'（未済）のレコードのみ抽出 |

#### DDステートメント

| DD名 | DSN | DISP | 説明 |
|-----|-----|------|-----|
| SORTIN | SEC.NBAT.YAKJIN.D&PROCDT | SHR | 約定情報ファイル（入力） |
| SORTOUT | &&COMMST | NEW,PASS,DELETE | 手数料計算対象約定ファイル（一時データセット） |
| SORTWK01〜03 | - | - | SORTワーク領域（各10シリンダ） |

---

### 3.2 STEP020：手数料計算処理（SECB030）

#### 目的

手数料計算対象約定ファイル（COMMST）を入力とし、大蔵省令第60号に基づく手数料計算を実行する。消費税（3%）を加算した手数料合計額および受渡金額を算出し、手数料計算結果ファイル（COMREAL）・手数料集計ファイル（COMAGG）を出力する。また、約定情報ファイル（YAKJIN）の手数料計算済みフラグを更新する。

#### 実行条件

`COND=(0,NE,STEP010)` ：STEP010が正常終了（RC=0）した場合のみ実行。

#### JCL

```jcl
//STEP020  EXEC PGM=SECB030,REGION=16M,
//             COND=(0,NE,STEP010)
//STEPLIB  DD  DSN=SEC.NBAT.LOADLIB,DISP=SHR
//SYSOUT   DD  SYSOUT=X
//*    --- 入力ファイル ---
//COMMST   DD  DSN=&&COMMST,
//             DISP=(OLD,DELETE,DELETE)
//YAKJIN   DD  DSN=SEC.NBAT.YAKJIN.D&PROCDT,
//             DISP=SHR
//NBATPRM  DD  DSN=SEC.NBAT.PRMFILE,
//             DISP=SHR
//*    --- 出力ファイル ---
//COMREAL  DD  DSN=&&COMREALWK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=160,BLKSIZE=6400)
//COMAGG   DD  DSN=&&COMAGGWK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(5,2),RLSE),
//             DCB=(RECFM=FB,LRECL=80,BLKSIZE=6400)
//COMERR   DD  DSN=SEC.NBAT.COMERR.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//NBAT030L DD  DSN=SEC.NBAT.LOG.NBAT030.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=133,BLKSIZE=5985)
//*    --- ワークファイル ---
//COMSWRK  DD  DSN=&&COMSWRK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=160,BLKSIZE=6400)
//*    --- DB2 プラン ---
//DSNDB    DD  DSN=DSN.DBRMLIB,DISP=SHR
```

#### DDステートメント

| DD名 | DSN | DISP | LRECL | 説明 |
|-----|-----|------|-------|-----|
| COMMST | &&COMMST | OLD,DELETE,DELETE | 120 | 手数料計算対象約定ファイル（STEP010引渡し） |
| YAKJIN | SEC.NBAT.YAKJIN.D&PROCDT | SHR | 120 | 約定情報ファイル（I-O：計算済みフラグ更新） |
| NBATPRM | SEC.NBAT.PRMFILE | SHR | 80 | バッチ処理パラメータファイル |
| COMREAL | &&COMREALWK | NEW,PASS,DELETE | 160 | 手数料計算結果ファイル（一時） |
| COMAGG | &&COMAGGWK | NEW,PASS,DELETE | 80 | 手数料集計ファイル（一時） |
| COMERR | SEC.NBAT.COMERR.D&PROCDT | NEW,CATLG,DELETE | 120 | 手数料計算エラーファイル |
| NBAT030L | SEC.NBAT.LOG.NBAT030.D&PROCDT | NEW,CATLG,DELETE | 133 | 処理結果ログファイル |
| COMSWRK | &&COMSWRK | NEW,PASS,DELETE | 160 | 手数料計算ソートワークファイル（一時） |
| DSNDB | DSN.DBRMLIB | SHR | - | DB2 DBRMライブラリ |

#### 復帰コード

| RC | 意味 | 後続処理 |
|----|-----|---------|
| 0 | 正常終了 | STEP030・STEP040実行 |
| 8 | 継続エラー（E201〜E203） | STEP030・STEP040実行（エラーレコードはCOMERRへ出力） |
| 12 | 致命的エラー（E001〜E016、エラー件数超過） | STEP030・STEP040スキップ |
| 16 | 異常終了（ABEND） | STEP050実行 |

---

### 3.3 STEP030：手数料計算結果ファイル コピー

#### 目的

STEP020で作成した手数料計算結果ファイル（一時データセット）を本番データセットへコピーする。

#### 実行条件

`COND=((0,NE,STEP010),(8,LT,STEP020))` ：STEP010が正常終了かつSECB030のRC≦8の場合のみ実行。

#### JCL

```jcl
//STEP030  EXEC PGM=IEBGENER,REGION=2M,
//             COND=((0,NE,STEP010),(8,LT,STEP020))
//SYSOUT   DD  SYSOUT=X
//SYSPRINT DD  SYSOUT=X
//SYSUT1   DD  DSN=&&COMREALWK,
//             DISP=(OLD,DELETE,DELETE)
//SYSUT2   DD  DSN=SEC.NBAT.COMREAL.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=160,BLKSIZE=6400)
//SYSIN    DD  DUMMY
```

#### DDステートメント

| DD名 | DSN | DISP | 説明 |
|-----|-----|------|-----|
| SYSUT1 | &&COMREALWK | OLD,DELETE,DELETE | 手数料計算結果ファイル（一時、コピー後削除） |
| SYSUT2 | SEC.NBAT.COMREAL.D&PROCDT | NEW,CATLG,DELETE | 手数料計算結果ファイル（本番、カタログ登録） |

---

### 3.4 STEP040：手数料集計ファイル コピー

#### 目的

STEP020で作成した手数料集計ファイル（一時データセット）を本番データセットへコピーする。

#### 実行条件

`COND=((0,NE,STEP010),(8,LT,STEP020))` ：STEP010が正常終了かつSECB030のRC≦8の場合のみ実行。

#### JCL

```jcl
//STEP040  EXEC PGM=IEBGENER,REGION=2M,
//             COND=((0,NE,STEP010),(8,LT,STEP020))
//SYSOUT   DD  SYSOUT=X
//SYSPRINT DD  SYSOUT=X
//SYSUT1   DD  DSN=&&COMAGGWK,
//             DISP=(OLD,DELETE,DELETE)
//SYSUT2   DD  DSN=SEC.NBAT.COMAGG.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(5,2),RLSE),
//             DCB=(RECFM=FB,LRECL=80,BLKSIZE=6400)
//SYSIN    DD  DUMMY
```

#### DDステートメント

| DD名 | DSN | DISP | 説明 |
|-----|-----|------|-----|
| SYSUT1 | &&COMAGGWK | OLD,DELETE,DELETE | 手数料集計ファイル（一時、コピー後削除） |
| SYSUT2 | SEC.NBAT.COMAGG.D&PROCDT | NEW,CATLG,DELETE | 手数料集計ファイル（本番、カタログ登録） |

---

### 3.5 STEP050：異常終了通知

#### 目的

SECB030が異常終了（RC=16）した場合のみ実行するダミーステップ。JES2ジョブログにABEND情報を記録し、運用担当者への通知トリガーとして機能する。

#### 実行条件

`COND=(16,EQ,STEP020)` ：STEP020のRC=16の場合のみ実行。

#### JCL

```jcl
//STEP050  EXEC PGM=IEFBR14,REGION=1M,
//             COND=(16,EQ,STEP020)
//SYSOUT   DD  SYSOUT=X
```

---

## 第4章 データセット一覧

### 4.1 入力データセット

| DSN | RECFM | LRECL | BLKSIZE | 説明 |
|-----|-------|-------|---------|-----|
| SEC.NBAT.YAKJIN.D&PROCDT | FB | 120 | 6000 | 約定情報ファイル（KSDS、STEP010入力・STEP020 I-O） |
| SEC.NBAT.PRMFILE | FB | 80 | 6400 | バッチ処理パラメータファイル |

### 4.2 出力データセット（本番）

| DSN | RECFM | LRECL | BLKSIZE | 説明 |
|-----|-------|-------|---------|-----|
| SEC.NBAT.COMREAL.D&PROCDT | FB | 160 | 6400 | 手数料計算結果ファイル |
| SEC.NBAT.COMAGG.D&PROCDT | FB | 80 | 6400 | 手数料集計ファイル |
| SEC.NBAT.COMERR.D&PROCDT | FB | 120 | 6000 | 手数料計算エラーファイル |
| SEC.NBAT.LOG.NBAT030.D&PROCDT | FB | 133 | 5985 | 処理結果ログファイル |

### 4.3 一時データセット（ジョブ内受渡し）

| DSN | RECFM | LRECL | BLKSIZE | 説明 |
|-----|-------|-------|---------|-----|
| &&COMMST | FB | 120 | 6000 | 手数料計算対象約定ファイル（STEP010→STEP020） |
| &&COMREALWK | FB | 160 | 6400 | 手数料計算結果ファイル（STEP020→STEP030） |
| &&COMAGGWK | FB | 80 | 6400 | 手数料集計ファイル（STEP020→STEP040） |
| &&COMSWRK | FB | 160 | 6400 | 手数料計算ソートワークファイル（STEP020内部） |

---

## 第5章 実行制御

### 5.1 ジョブ実行フロー

```
STEP010（SORT）
    │ RC=0
    ▼
STEP020（SECB030）
    ├─ RC=0 or RC=8 ──→ STEP030（IEBGENER：COMREAL本番コピー）
    │                  → STEP040（IEBGENER：COMAGG本番コピー）
    └─ RC=16 ──────→ STEP050（IEFBR14：異常終了通知）
```

### 5.2 先行・後続ジョブ

| 区分 | ジョブID | 条件 |
|-----|---------|-----|
| 先行ジョブ | NBAT020（損益計算処理） | NBAT020 正常終了後に起動 |
| 後続ジョブ | NBAT040（税務計算処理） | NBAT030 正常終了後に起動 |

### 5.3 異常時対応

| 異常内容 | 対応手順 |
|---------|---------|
| STEP010 SORT異常 | SORTメッセージを確認。入力ファイル（YAKJIN）の存在・DCBを確認後、ジョブ再実行 |
| STEP020 RC=8 | COMERRファイルを確認。エラー内容に応じてデータ修正後、必要に応じて再実行 |
| STEP020 RC=12 | NBATログ・コンソールメッセージを確認。致命的エラーの原因を解消後、ジョブ再実行 |
| STEP020 RC=16 | ABENDダンプを解析。プログラム障害の場合はシステム担当者へ連絡 |
| STEP030/040 異常 | IEBGENERメッセージを確認。出力DSNの重複・スペース不足を確認後、再実行 |

---

## 第6章 運用情報

### 6.1 実行スケジュール

| 項目 | 内容 |
|-----|------|
| 実行タイミング | 毎営業日 夜間バッチ（NBAT020正常終了後） |
| 想定実行時間 | 約15〜30分（約定件数により変動） |
| CPU時間上限 | 60分 |
| 実行クラス | CLASS=B（夜間バッチ専用） |

### 6.2 リソース見積もり

| リソース | 見積もり |
|---------|---------|
| 仮想記憶 | 16MB（REGION=16M） |
| SORTワーク | 約30シリンダ（SORTWK01〜03 各10シリンダ） |
| COMMST（一時） | 約20シリンダ（最大約定件数想定） |
| COMREALWK（一時） | 約20シリンダ |
| COMAGGWK（一時） | 約5シリンダ |
| COMSWRK（一時） | 約20シリンダ |
| COMREAL（本番） | 約20シリンダ（日次保存） |
| COMAGG（本番） | 約5シリンダ（日次保存） |

### 6.3 注意事項

1. **YAKJIN更新**: STEP020でYAKJINファイルの手数料計算済みフラグ（97バイト目）を'1'に更新する。ジョブ再実行時は更新済みレコードが除外されるため、二重計算は発生しない。
2. **消費税率**: 本JCLは消費税率3%（1990年施行）を前提とする。税率変更時はSECB030の再コンパイルが必要。
3. **最低手数料**: 計算結果が1,000円未満の場合は最低手数料1,000円を適用する。COMREALの最低手数料適用フラグで識別可能。
4. **エラー件数上限**: エラー件数が100件を超えた場合、SECB030はRC=12で強制終了する。
5. **DSN命名規則**: `D&PROCDT` は処理日付（YYYYMMDD形式）に展開されるシンボリックパラメータ。

---

*END OF DOCUMENT*