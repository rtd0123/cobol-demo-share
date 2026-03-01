# 夜間バッチ JCL設計書

| 項目 | 内容 |
|-----|------|
| ドキュメントID | SEC-BAT-CD-004 |
| ドキュメント名 | 夜間バッチ JCL設計書（NBAT040 税務計算処理） |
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
| JCLメンバ名 | NBAT040 |
| ジョブID | NBAT040 |
| ジョブ名 | 税務計算処理 |
| 実行プログラム | SECB040 |
| 参照ジョブ設計書 | SEC-BAT-JD-001-02（第7章 NBAT040詳細） |
| 参照機能設計書 | SEC-BAT-FD-004（税務計算処理 機能設計書） |
| 実行環境 | IBM 3090-600J / MVS/ESA v4.2 / JES2 |
| 格納ライブラリ | SEC.NBAT.JCLLIB |

### 1.2 ジョブ構成

| ステップ名 | 実行PGM | 処理概要 | 実行条件 |
|---------|--------|---------|---------|
| STEP010 | SORT | 手数料計算結果ファイル ソート（顧客コード・約定番号順、売付約定のみ抽出） | 無条件 |
| STEP020 | SORT | 実現損益計算結果ファイル ソート（顧客コード・約定番号順） | STEP010 正常終了時 |
| STEP030 | SECB040 | 税務計算処理メイン | STEP010・STEP020 両方正常終了時 |
| STEP040 | IEBGENER | 税務計算結果ファイルを本番DSNへコピー | STEP030 RC≦8時 |
| STEP050 | IEFBR14 | 異常終了時ダミーステップ（SECB040 ABEND時） | STEP030 RC=16時 |

---

## 第2章 JOB文

### 2.1 JOB文パラメータ

```jcl
//NBAT040  JOB (SECACCT,0040),'TAX CALC',
//             CLASS=B,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=SECOPER,
//             TIME=(60,0),
//             REGION=32M
```

| パラメータ | 値 | 説明 |
|---------|---|-----|
| アカウント | (SECACCT,0040) | 会計コード：証券基幹システム、コスト番号：0040（夜間バッチ） |
| ジョブ名称 | 'TAX CALC' | JES2ジョブログ表示名 |
| CLASS | B | バッチジョブクラス（夜間バッチ専用クラス） |
| MSGCLASS | X | ジョブログ出力先（JES2スプール保持） |
| MSGLEVEL | (1,1) | JCL全文・全メッセージを出力 |
| NOTIFY | SECOPER | 完了通知先ユーザID（システム運用部オペレータ） |
| TIME | (60,0) | CPU時間上限：60分（超過時ABEND） |
| REGION | 32M | 仮想記憶域上限：32MB（源泉徴収選択口座テーブル50万件分を確保） |

---

## 第3章 ステップ詳細

### 3.1 STEP010：手数料計算結果ファイル ソート

#### 目的

手数料計算結果ファイル（COMREAL）から売付約定レコードのみを抽出し、顧客コード・約定番号順にソートして税務計算用売付約定ファイル（COMRST）を作成する。

#### JCL

```jcl
//STEP010  EXEC PGM=SORT,REGION=4M,
//             PARM='CORE=MAX'
//STEPLIB  DD  DSN=SYS1.SORTLIB,DISP=SHR
//SYSOUT   DD  SYSOUT=X
//SORTWK01 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTWK02 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTWK03 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTIN   DD  DSN=SEC.NBAT.COMREAL.D&PROCDT,
//             DISP=SHR
//SORTOUT  DD  DSN=&&COMRST,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=160,BLKSIZE=6400)
//SYSIN    DD  *
  SORT FIELDS=(1,7,CH,A,8,10,CH,A),
       EQUALS
  INCLUDE COND=(18,1,CH,EQ,C'2')
/*
```

#### SORTパラメータ説明

| パラメータ | 内容 |
|---------|-----|
| SORT FIELDS | 顧客コード（1-7バイト、昇順）、約定番号（8-17バイト、昇順）でソート |
| INCLUDE COND | 売買区分（18バイト目）='2'（売付）のレコードのみ抽出 |

#### DDステートメント

| DD名 | DSN | DISP | 説明 |
|-----|-----|------|-----|
| SORTIN | SEC.NBAT.COMREAL.D&PROCDT | SHR | 手数料計算結果ファイル（入力） |
| SORTOUT | &&COMRST | NEW,PASS,DELETE | 税務計算用売付約定ファイル（一時データセット） |
| SORTWK01〜03 | - | - | SORTワーク領域（各10シリンダ） |

---

### 3.2 STEP020：実現損益計算結果ファイル ソート

#### 目的

実現損益計算結果ファイル（PLREAL）を顧客コード・約定番号順にソートして税務計算用実現損益ファイル（PLRST）を作成する。

#### 実行条件

`COND=(0,NE,STEP010)` ：STEP010が正常終了（RC=0）した場合のみ実行。

#### JCL

```jcl
//STEP020  EXEC PGM=SORT,REGION=4M,
//             PARM='CORE=MAX',
//             COND=(0,NE,STEP010)
//STEPLIB  DD  DSN=SYS1.SORTLIB,DISP=SHR
//SYSOUT   DD  SYSOUT=X
//SORTWK01 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTWK02 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTWK03 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTIN   DD  DSN=SEC.NBAT.PLREAL.D&PROCDT,
//             DISP=SHR
//SORTOUT  DD  DSN=&&PLRST,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=200,BLKSIZE=6000)
//SYSIN    DD  *
  SORT FIELDS=(1,7,CH,A,8,10,CH,A),
       EQUALS
/*
```

#### SORTパラメータ説明

| パラメータ | 内容 |
|---------|-----|
| SORT FIELDS | 顧客コード（1-7バイト、昇順）、約定番号（8-17バイト、昇順）でソート |
| INCLUDE COND | 全レコードを対象（INCLUDE条件なし） |

#### DDステートメント

| DD名 | DSN | DISP | 説明 |
|-----|-----|------|-----|
| SORTIN | SEC.NBAT.PLREAL.D&PROCDT | SHR | 実現損益計算結果ファイル（入力） |
| SORTOUT | &&PLRST | NEW,PASS,DELETE | 税務計算用実現損益ファイル（一時データセット） |
| SORTWK01〜03 | - | - | SORTワーク領域（各10シリンダ） |

---

### 3.3 STEP030：税務計算処理（SECB040）

#### 目的

税務計算用売付約定ファイル（COMRST）および税務計算用実現損益ファイル（PLRST）を入力とし、租税特別措置法第37条の11に基づく源泉徴収税額を計算する。源泉徴収選択口座（口座種別='2'）の顧客のみを対象とし、売付約定金額の0.3%を源泉徴収税額として計算する。税務計算結果ファイル（TAXREAL）・税務計算エラーファイル（TAXERR）を出力し、年次源泉徴収累計ファイル（WITHCUMY）を更新する。

#### 実行条件

`COND=((0,NE,STEP010),(0,NE,STEP020))` ：STEP010・STEP020の両方が正常終了（RC=0）した場合のみ実行。

#### JCL

```jcl
//STEP030  EXEC PGM=SECB040,REGION=32M,
//             COND=((0,NE,STEP010),(0,NE,STEP020))
//STEPLIB  DD  DSN=SEC.NBAT.LOADLIB,DISP=SHR
//SYSOUT   DD  SYSOUT=X
//*    --- 入力ファイル ---
//COMREAL  DD  DSN=&&COMRST,
//             DISP=(OLD,DELETE,DELETE)
//PLREAL   DD  DSN=&&PLRST,
//             DISP=(OLD,DELETE,DELETE)
//CUSTMST  DD  DSN=SEC.MAST.CUSTMST,
//             DISP=SHR
//WITHCUMY DD  DSN=SEC.NBAT.WITHCUMY,
//             DISP=SHR
//NBATPRM  DD  DSN=SEC.NBAT.PRMFILE,
//             DISP=SHR
//*    --- 出力ファイル ---
//TAXREAL  DD  DSN=&&TAXREALWK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//TAXERR   DD  DSN=SEC.NBAT.TAXERR.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//NBAT040L DD  DSN=SEC.NBAT.LOG.NBAT040.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=133,BLKSIZE=5985)
//*    --- ワークファイル ---
//SELLWRK  DD  DSN=&&SELLWRK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(10,5),RLSE),
//             DCB=(RECFM=FB,LRECL=40,BLKSIZE=6000)
//PLWRK    DD  DSN=&&PLWRK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(10,5),RLSE),
//             DCB=(RECFM=FB,LRECL=60,BLKSIZE=6000)
//*    --- DB2 プラン ---
//DSNDB    DD  DSN=DSN.DBRMLIB,DISP=SHR
```

#### DDステートメント

| DD名 | DSN | DISP | LRECL | 説明 |
|-----|-----|------|-------|-----|
| COMREAL | &&COMRST | OLD,DELETE,DELETE | 160 | 税務計算用売付約定ファイル（STEP010引渡し） |
| PLREAL | &&PLRST | OLD,DELETE,DELETE | 200 | 税務計算用実現損益ファイル（STEP020引渡し） |
| CUSTMST | SEC.MAST.CUSTMST | SHR | - | 顧客マスタファイル（VSAM KSDS、口座種別確認用） |
| WITHCUMY | SEC.NBAT.WITHCUMY | SHR | - | 年次源泉徴収累計ファイル（VSAM KSDS、I-O） |
| NBATPRM | SEC.NBAT.PRMFILE | SHR | 80 | バッチ処理パラメータファイル |
| TAXREAL | &&TAXREALWK | NEW,PASS,DELETE | 120 | 税務計算結果ファイル（一時） |
| TAXERR | SEC.NBAT.TAXERR.D&PROCDT | NEW,CATLG,DELETE | 120 | 税務計算エラーファイル |
| NBAT040L | SEC.NBAT.LOG.NBAT040.D&PROCDT | NEW,CATLG,DELETE | 133 | 処理結果ログファイル |
| SELLWRK | &&SELLWRK | NEW,PASS,DELETE | 40 | 売付約定金額集計ワークファイル（一時） |
| PLWRK | &&PLWRK | NEW,PASS,DELETE | 60 | 実現損益集計ワークファイル（一時） |
| DSNDB | DSN.DBRMLIB | SHR | - | DB2 DBRMライブラリ |

#### 復帰コード

| RC | 意味 | 後続処理 |
|----|-----|---------|
| 0 | 正常終了 | STEP040実行 |
| 8 | 継続エラー（エラー件数1件以上100件以下） | STEP040実行（エラーレコードはTAXERRへ出力） |
| 12 | 致命的エラー（E001〜E024、E301、エラー件数超過） | STEP040スキップ |
| 16 | 異常終了（ABEND） | STEP050実行 |

---

### 3.4 STEP040：税務計算結果ファイル コピー

#### 目的

STEP030で作成した税務計算結果ファイル（一時データセット）を本番データセットへコピーする。

#### 実行条件

`COND=((0,NE,STEP010),(0,NE,STEP020),(8,LT,STEP030))` ：STEP010・STEP020が正常終了かつSECB040のRC≦8の場合のみ実行。

#### JCL

```jcl
//STEP040  EXEC PGM=IEBGENER,REGION=2M,
//             COND=((0,NE,STEP010),(0,NE,STEP020),(8,LT,STEP030))
//SYSOUT   DD  SYSOUT=X
//SYSPRINT DD  SYSOUT=X
//SYSUT1   DD  DSN=&&TAXREALWK,
//             DISP=(OLD,DELETE,DELETE)
//SYSUT2   DD  DSN=SEC.NBAT.TAXREAL.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//SYSIN    DD  DUMMY
```

#### DDステートメント

| DD名 | DSN | DISP | 説明 |
|-----|-----|------|-----|
| SYSUT1 | &&TAXREALWK | OLD,DELETE,DELETE | 税務計算結果ファイル（一時、コピー後削除） |
| SYSUT2 | SEC.NBAT.TAXREAL.D&PROCDT | NEW,CATLG,DELETE | 税務計算結果ファイル（本番、カタログ登録） |

---

### 3.5 STEP050：異常終了通知

#### 目的

SECB040が異常終了（RC=16）した場合のみ実行するダミーステップ。JES2ジョブログにABEND情報を記録し、運用担当者への通知トリガーとして機能する。

#### 実行条件

`COND=(16,EQ,STEP030)` ：STEP030のRC=16の場合のみ実行。

#### JCL

```jcl
//STEP050  EXEC PGM=IEFBR14,REGION=1M,
//             COND=(16,EQ,STEP030)
//SYSOUT   DD  SYSOUT=X
```

---

## 第4章 データセット一覧

### 4.1 入力データセット

| DSN | RECFM | LRECL | BLKSIZE | 説明 |
|-----|-------|-------|---------|-----|
| SEC.NBAT.COMREAL.D&PROCDT | FB | 160 | 6400 | 手数料計算結果ファイル（STEP010入力） |
| SEC.NBAT.PLREAL.D&PROCDT | FB | 200 | 6000 | 実現損益計算結果ファイル（STEP020入力） |
| SEC.MAST.CUSTMST | VSAM KSDS | - | - | 顧客マスタファイル（STEP030入力） |
| SEC.NBAT.WITHCUMY | VSAM KSDS | - | - | 年次源泉徴収累計ファイル（STEP030 I-O） |
| SEC.NBAT.PRMFILE | FB | 80 | 6400 | バッチ処理パラメータファイル |

### 4.2 出力データセット（本番）

| DSN | RECFM | LRECL | BLKSIZE | 説明 |
|-----|-------|-------|---------|-----|
| SEC.NBAT.TAXREAL.D&PROCDT | FB | 120 | 6000 | 税務計算結果ファイル |
| SEC.NBAT.TAXERR.D&PROCDT | FB | 120 | 6000 | 税務計算エラーファイル |
| SEC.NBAT.LOG.NBAT040.D&PROCDT | FB | 133 | 5985 | 処理結果ログファイル |

### 4.3 一時データセット（ジョブ内受渡し）

| DSN | RECFM | LRECL | BLKSIZE | 説明 |
|-----|-------|-------|---------|-----|
| &&COMRST | FB | 160 | 6400 | 税務計算用売付約定ファイル（STEP010→STEP030） |
| &&PLRST | FB | 200 | 6000 | 税務計算用実現損益ファイル（STEP020→STEP030） |
| &&TAXREALWK | FB | 120 | 6000 | 税務計算結果ファイル（STEP030→STEP040） |
| &&SELLWRK | FB | 40 | 6000 | 売付約定金額集計ワークファイル（STEP030内部） |
| &&PLWRK | FB | 60 | 6000 | 実現損益集計ワークファイル（STEP030内部） |

---

## 第5章 実行制御

### 5.1 ジョブ実行フロー

```
STEP010（SORT：COMREAL→COMRST）
    │ RC=0
    ▼
STEP020（SORT：PLREAL→PLRST）
    │ RC=0
    ▼
STEP030（SECB040）
    ├─ RC=0 or RC=8 ──→ STEP040（IEBGENER：TAXREAL本番コピー）
    └─ RC=16 ──────→ STEP050（IEFBR14：異常終了通知）
```

### 5.2 先行・後続ジョブ

| 区分 | ジョブID | 条件 |
|-----|---------|-----|
| 先行ジョブ | NBAT020（損益計算処理） | NBAT020 正常終了後に起動 |
| 先行ジョブ | NBAT030（手数料計算処理） | NBAT030 正常終了後に起動 |
| 後続ジョブ | NBAT050（帳票出力処理） | NBAT040 正常終了後に起動 |

### 5.3 異常時対応

| 異常内容 | 対応手順 |
|---------|---------|
| STEP010 SORT異常 | SORTメッセージを確認。入力ファイル（COMREAL）の存在・DCBを確認後、ジョブ再実行 |
| STEP020 SORT異常 | SORTメッセージを確認。入力ファイル（PLREAL）の存在・DCBを確認後、ジョブ再実行 |
| STEP030 RC=8 | TAXERRファイルを確認。エラー内容に応じてデータ修正後、必要に応じて再実行 |
| STEP030 RC=12 | NBAT040Lログ・コンソールメッセージを確認。致命的エラーの原因を解消後、ジョブ再実行 |
| STEP030 RC=16 | ABENDダンプを解析。プログラム障害の場合はシステム担当者へ連絡 |
| STEP040 異常 | IEBGENERメッセージを確認。出力DSNの重複・スペース不足を確認後、再実行 |

---

## 第6章 運用情報

### 6.1 実行スケジュール

| 項目 | 内容 |
|-----|------|
| 実行タイミング | 毎営業日 夜間バッチ（NBAT020・NBAT030両方正常終了後） |
| 想定実行時間 | 約20〜40分（処理顧客数により変動） |
| CPU時間上限 | 60分 |
| 実行クラス | CLASS=B（夜間バッチ専用） |

### 6.2 リソース見積もり

| リソース | 見積もり |
|---------|---------|
| 仮想記憶 | 32MB（REGION=32M）※源泉徴収選択口座テーブル50万件分を確保 |
| SORTワーク（STEP010） | 約30シリンダ（SORTWK01〜03 各10シリンダ） |
| SORTワーク（STEP020） | 約30シリンダ（SORTWK01〜03 各10シリンダ） |
| COMRST（一時） | 約20シリンダ（最大売付約定件数想定） |
| PLRST（一時） | 約20シリンダ（最大実現損益件数想定） |
| TAXREALWK（一時） | 約20シリンダ（最大処理顧客数想定） |
| SELLWRK（一時） | 約10シリンダ |
| PLWRK（一時） | 約10シリンダ |
| TAXREAL（本番） | 約20シリンダ（日次保存） |

### 6.3 注意事項

1. **REGION=32M**: SECB040は源泉徴収選択口座テーブル（最大50万件）をメモリ上に展開するため、REGION=32Mを指定する。REGION不足の場合はS878 ABENDが発生する。
2. **源泉徴収税率**: 本JCLは源泉徴収税率0.3%（売付約定金額の3/1000）を前提とする。税率変更時はSECB040の再コンパイルが必要。
3. **年度末処理**: バッチ処理パラメータファイル（NBATPRM）の年度末フラグ（YEAREND-FLG）='1'の場合、SECB040は年次確定処理を実行し、DB2テーブル（T_WITHHOLDING_YEAR）へINSERTする。年度末処理は3月末営業日のみ実行される。
4. **WITHCUMY更新**: SECB040はWITHCUMY（年次源泉徴収累計ファイル）をI-Oでオープンし、当日の源泉徴収税額を累計に加算する。ジョブ再実行時は二重加算が発生するため、再実行前にWITHCUMYの当日分を手動でロールバックすること。
5. **エラー件数上限**: エラー件数が100件を超えた場合、SECB040はRC=12で強制終了する。
6. **DSN命名規則**: `D&PROCDT` は処理日付（YYYYMMDD形式）に展開されるシンボリックパラメータ。

---

*END OF DOCUMENT*