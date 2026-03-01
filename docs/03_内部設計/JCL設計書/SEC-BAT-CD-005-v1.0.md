# 夜間バッチ JCL設計書

| 項目 | 内容 |
|-----|------|
| ドキュメントID | SEC-BAT-CD-005 |
| ドキュメント名 | 夜間バッチ JCL設計書（NBAT050 帳票出力処理） |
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
| JCLメンバ名 | NBAT050 |
| ジョブID | NBAT050 |
| ジョブ名 | 帳票出力処理 |
| 実行プログラム | SECB050 |
| 参照ジョブ設計書 | SEC-BAT-JD-001-02（第8章 NBAT050詳細） |
| 参照機能設計書 | SEC-BAT-FD-005（帳票出力処理 機能設計書） |
| 実行環境 | IBM 3090-600J / MVS/ESA v4.2 / JES2 |
| 格納ライブラリ | SEC.NBAT.JCLLIB |

### 1.2 ジョブ構成

| ステップ名 | 実行PGM | 処理概要 | 実行条件 |
|---------|--------|---------|---------|
| STEP010 | SORT | 約定ファイル ソート（顧客コード・約定番号順） | 無条件 |
| STEP020 | SORT | 顧客有価証券残高ファイル ソート（顧客コード・銘柄コード順） | STEP010 正常終了時 |
| STEP030 | SORT | 実現損益計算結果ファイル ソート（顧客コード・約定番号順） | STEP010・STEP020 両方正常終了時 |
| STEP040 | SECB050 | 帳票出力処理メイン | STEP010〜STEP030 全て正常終了時 |
| STEP050 | IEBGENER | 帳票出力データファイルを本番DSNへコピー | STEP040 RC≦8時 |
| STEP060 | IEFBR14 | 異常終了時ダミーステップ（SECB050 ABEND時） | STEP040 RC=16時 |

---

## 第2章 JOB文

### 2.1 JOB文パラメータ

```jcl
//NBAT050  JOB (SECACCT,0050),'RPT OUTPUT',
//             CLASS=B,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=SECOPER,
//             TIME=(120,0),
//             REGION=64M
```

| パラメータ | 値 | 説明 |
|---------|---|-----|
| アカウント | (SECACCT,0050) | 会計コード：証券基幹システム、コスト番号：0050（夜間バッチ） |
| ジョブ名称 | 'RPT OUTPUT' | JES2ジョブログ表示名 |
| CLASS | B | バッチジョブクラス（夜間バッチ専用クラス） |
| MSGCLASS | X | ジョブログ出力先（JES2スプール保持） |
| MSGLEVEL | (1,1) | JCL全文・全メッセージを出力 |
| NOTIFY | SECOPER | 完了通知先ユーザID（システム運用部オペレータ） |
| TIME | (120,0) | CPU時間上限：120分（超過時ABEND）※帳票生成は処理量が多いため余裕を持たせる |
| REGION | 64M | 仮想記憶域上限：64MB（顧客マスタ100万件・銘柄マスタ5千件のメモリ展開に必要） |

---

## 第3章 ステップ詳細

### 3.1 STEP010：約定ファイル ソート

#### 目的

帳票出力処理（SECB050）が顧客コード順に取引報告書を生成するため、約定ファイルを顧客コード・約定番号順にソートする。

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
//SORTOUT  DD  DSN=&&YAKJST,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(30,15),RLSE),
//             DCB=(RECFM=FB,LRECL=100,BLKSIZE=6000)
//SYSIN    DD  *
  SORT FIELDS=(1,7,CH,A,8,10,CH,A),
       EQUALS
/*
```

#### ソート制御カード説明

| 項目 | 内容 |
|-----|------|
| ソートキー1 | 位置1〜7（顧客コード）昇順 |
| ソートキー2 | 位置8〜17（約定番号）昇順 |
| EQUALS | 同一キーのレコード順序を保持 |

#### DD文説明

| DD名 | DSN | 説明 |
|-----|-----|-----|
| SORTIN | SEC.NBAT.YAKJIN.D&PROCDT | 約定ファイル（処理日付付き） |
| SORTOUT | &&YAKJST | ソート済み約定ファイル（一時データセット） |

---

### 3.2 STEP020：顧客有価証券残高ファイル ソート

#### 目的

帳票出力処理（SECB050）が顧客コード順に残高報告書を生成するため、顧客有価証券残高ファイルを顧客コード・銘柄コード順にソートする。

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
//SORTIN   DD  DSN=SEC.NBAT.CUSTBAL,
//             DISP=SHR
//SORTOUT  DD  DSN=&&CUSTBST,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(30,15),RLSE),
//             DCB=(RECFM=FB,LRECL=80,BLKSIZE=6400)
//SYSIN    DD  *
  SORT FIELDS=(1,7,CH,A,8,6,CH,A),
       EQUALS
/*
```

#### ソート制御カード説明

| 項目 | 内容 |
|-----|------|
| ソートキー1 | 位置1〜7（顧客コード）昇順 |
| ソートキー2 | 位置8〜13（銘柄コード）昇順 |
| EQUALS | 同一キーのレコード順序を保持 |

#### 実行条件

| 条件 | 内容 |
|-----|------|
| COND=(0,NE,STEP010) | STEP010のRCが0でない場合はスキップ（STEP010正常終了時のみ実行） |

---

### 3.3 STEP030：実現損益計算結果ファイル ソート

#### 目的

帳票出力処理（SECB050）が顧客コード順に損益計算書を生成するため、実現損益計算結果ファイルを顧客コード・約定番号順にソートする。

#### JCL

```jcl
//STEP030  EXEC PGM=SORT,REGION=4M,
//             PARM='CORE=MAX',
//             COND=((0,NE,STEP010),(0,NE,STEP020))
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

#### 実行条件

| 条件 | 内容 |
|-----|------|
| COND=((0,NE,STEP010),(0,NE,STEP020)) | STEP010またはSTEP020のRCが0でない場合はスキップ |

---

### 3.4 STEP040：帳票出力処理（SECB050）

#### 目的

各種帳票データ（取引報告書・残高報告書・損益計算書・月次取引明細書・年間取引報告書）を生成し、帳票出力データファイルへ統合出力する。

#### JCL

```jcl
//STEP040  EXEC PGM=SECB050,REGION=64M,
//             COND=((0,NE,STEP010),(0,NE,STEP020),(0,NE,STEP030))
//STEPLIB  DD  DSN=SEC.NBAT.LOADLIB,DISP=SHR
//SYSOUT   DD  SYSOUT=X
```

#### 実行条件

| 条件 | 内容 |
|-----|------|
| COND=((0,NE,STEP010),(0,NE,STEP020),(0,NE,STEP030)) | STEP010〜STEP030のいずれかのRCが0でない場合はスキップ |
| REGION=64M | 顧客マスタ100万件（約57MB）・銘柄マスタ5千件のメモリ展開に必要 |

#### DD文説明（入力ファイル）

| DD名 | DSN | 説明 |
|-----|-----|-----|
| YAKJIN | &&YAKJST | ソート済み約定ファイル（一時DS、STEP010出力） |
| CUSTBAL | &&CUSTBST | ソート済み顧客有価証券残高ファイル（一時DS、STEP020出力） |
| PLREAL | &&PLRST | ソート済み実現損益計算結果ファイル（一時DS、STEP030出力） |
| PLEVAL | SEC.NBAT.PLEVAL.D&PROCDT | 評価損益計算結果ファイル |
| COMREAL | SEC.NBAT.COMREAL.D&PROCDT | 手数料計算結果ファイル |
| TAXREAL | SEC.NBAT.TAXREAL.D&PROCDT | 税務計算結果ファイル |
| PLCUM | SEC.NBAT.PLCUM | 月次実現損益累計ファイル |
| WITHCUMY | SEC.NBAT.WITHCUMY | 年次源泉徴収累計ファイル |
| CUSTMST | SEC.MAST.CUSTMST | 顧客マスタファイル（最大100万件） |
| STKMST | SEC.MAST.STKMST | 銘柄マスタファイル（最大5千件） |
| NBATPRM | SEC.NBAT.PRMFILE | バッチ処理パラメータファイル |

#### DD文説明（出力ファイル）

| DD名 | DSN | 説明 |
|-----|-----|-----|
| RPTDATA | &&RPTDATAWK | 帳票出力データファイル（一時DS） |
| RPTERR | SEC.NBAT.RPTERR.D&PROCDT | 帳票出力エラーファイル |
| NBAT050L | SEC.NBAT.LOG.NBAT050.D&PROCDT | 処理結果ログファイル |

#### DD文説明（ワークファイル）

| DD名 | DSN | 説明 |
|-----|-----|-----|
| RPT001WRK | &&RPT001WK | 取引報告書ワークファイル（LRECL=132） |
| RPT002WRK | &&RPT002WK | 残高報告書ワークファイル（LRECL=132） |
| RPT003WRK | &&RPT003WK | 損益計算書ワークファイル（LRECL=132） |
| RPT004WRK | &&RPT004WK | 月次取引明細書ワークファイル（LRECL=132） |
| RPT005WRK | &&RPT005WK | 年間取引報告書ワークファイル（LRECL=132） |

#### リターンコード

| RC | 意味 | 後続処理 |
|----|-----|---------|
| 0 | 正常終了 | STEP050実行 |
| 4 | 警告終了（警告あり） | STEP050実行 |
| 8 | 警告終了（エラーあり） | STEP050実行 |
| 16 | 異常終了（ABEND） | STEP060実行、STEP050スキップ |

---

### 3.5 STEP050：帳票出力データファイルコピー

#### 目的

SECB050が生成した帳票出力データファイル（一時データセット）を本番データセット名でカタログする。

#### JCL

```jcl
//STEP050  EXEC PGM=IEBGENER,REGION=2M,
//             COND=((0,NE,STEP010),(0,NE,STEP020),(0,NE,STEP030),
//             (8,LT,STEP040))
//SYSOUT   DD  SYSOUT=X
//SYSPRINT DD  SYSOUT=X
//SYSUT1   DD  DSN=&&RPTDATAWK,
//             DISP=(OLD,DELETE,DELETE)
//SYSUT2   DD  DSN=SEC.NBAT.RPTDATA.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(100,50),RLSE),
//             DCB=(RECFM=FB,LRECL=132,BLKSIZE=6468)
//SYSIN    DD  DUMMY
```

#### 実行条件

| 条件 | 内容 |
|-----|------|
| (0,NE,STEP010)〜(0,NE,STEP030) | ソートステップのいずれかが異常終了した場合はスキップ |
| (8,LT,STEP040) | STEP040のRCが8より大きい場合（RC=16）はスキップ |

---

### 3.6 STEP060：異常終了通知ダミーステップ

#### 目的

SECB050が異常終了（RC=16）した場合に実行されるダミーステップ。ジョブログ上で異常終了を明示するために使用する。

#### JCL

```jcl
//STEP060  EXEC PGM=IEFBR14,REGION=1M,
//             COND=(16,EQ,STEP040)
//SYSOUT   DD  SYSOUT=X
```

#### 実行条件

| 条件 | 内容 |
|-----|------|
| COND=(16,EQ,STEP040) | STEP040のRCが16の場合のみ実行（SECB050 ABEND時） |

---

## 第4章 データセット一覧

### 4.1 入力データセット

| DSN | RECFM | LRECL | BLKSIZE | 説明 |
|-----|-------|-------|---------|-----|
| SEC.NBAT.YAKJIN.D&PROCDT | FB | 100 | 6000 | 約定ファイル（処理日付付き） |
| SEC.NBAT.CUSTBAL | FB | 80 | 6400 | 顧客有価証券残高ファイル |
| SEC.NBAT.PLREAL.D&PROCDT | FB | 200 | 6000 | 実現損益計算結果ファイル |
| SEC.NBAT.PLEVAL.D&PROCDT | FB | 200 | 6000 | 評価損益計算結果ファイル |
| SEC.NBAT.COMREAL.D&PROCDT | FB | 160 | 6400 | 手数料計算結果ファイル |
| SEC.NBAT.TAXREAL.D&PROCDT | FB | 120 | 6000 | 税務計算結果ファイル |
| SEC.NBAT.PLCUM | FB | 80 | 6400 | 月次実現損益累計ファイル |
| SEC.NBAT.WITHCUMY | FB | 80 | 6400 | 年次源泉徴収累計ファイル |
| SEC.MAST.CUSTMST | FB | 120 | 6000 | 顧客マスタファイル（最大100万件） |
| SEC.MAST.STKMST | FB | 60 | 6000 | 銘柄マスタファイル（最大5千件） |
| SEC.NBAT.PRMFILE | FB | 80 | 6400 | バッチ処理パラメータファイル |

### 4.2 出力データセット

| DSN | RECFM | LRECL | BLKSIZE | 説明 |
|-----|-------|-------|---------|-----|
| SEC.NBAT.RPTDATA.D&PROCDT | FB | 132 | 6468 | 帳票出力データファイル（本番） |
| SEC.NBAT.RPTERR.D&PROCDT | FB | 120 | 6000 | 帳票出力エラーファイル |
| SEC.NBAT.LOG.NBAT050.D&PROCDT | FB | 133 | 5985 | 処理結果ログファイル |

### 4.3 一時データセット

| DSN | RECFM | LRECL | BLKSIZE | 説明 |
|-----|-------|-------|---------|-----|
| &&YAKJST | FB | 100 | 6000 | ソート済み約定ファイル |
| &&CUSTBST | FB | 80 | 6400 | ソート済み顧客有価証券残高ファイル |
| &&PLRST | FB | 200 | 6000 | ソート済み実現損益計算結果ファイル |
| &&RPTDATAWK | FB | 132 | 6468 | 帳票出力データファイル（ワーク） |
| &&RPT001WK | FB | 132 | 6468 | 取引報告書ワークファイル |
| &&RPT002WK | FB | 132 | 6468 | 残高報告書ワークファイル |
| &&RPT003WK | FB | 132 | 6468 | 損益計算書ワークファイル |
| &&RPT004WK | FB | 132 | 6468 | 月次取引明細書ワークファイル |
| &&RPT005WK | FB | 132 | 6468 | 年間取引報告書ワークファイル |

---

## 第5章 実行制御

### 5.1 ジョブ起動条件

| 条件 | 内容 |
|-----|------|
| 先行ジョブ | NBAT040（税務計算処理）正常終了後 |
| 起動方式 | JES2ジョブスケジューラによる自動起動 |
| 実行時間帯 | 毎営業日 02:00〜04:00（目標） |

### 5.2 異常終了時の対応

| 異常ステップ | 対応手順 |
|-----------|---------|
| STEP010〜STEP030（SORT異常） | ソート入力ファイルの存在・内容を確認後、ジョブ再実行 |
| STEP040（SECB050異常） | NBAT050Lログファイルを確認し、エラー原因を特定後、ジョブ再実行 |
| STEP050（IEBGENER異常） | 出力DSNの重複・スペース不足を確認後、STEP050のみ再実行 |

### 5.3 リソース見積もり

| リソース | 見積もり値 | 根拠 |
|---------|---------|-----|
| CPU時間 | 約30〜60分 | 顧客100万件×5帳票の生成処理 |
| 仮想記憶 | 64MB | 顧客マスタ100万件（約57MB）＋プログラム領域 |
| DASD（一時DS） | 約500CYL | 各帳票ワークファイル合計 |
| DASD（出力DS） | 約100CYL | 帳票出力データファイル |

---

## 第6章 特記事項

### 6.1 REGION指定について

SECB050は顧客マスタ（最大100万件）と銘柄マスタ（最大5千件）をメモリ上のテーブルに展開するため、REGION=64Mが必要である。他のNBATジョブ（REGION=32M）より大きい値を指定していることに注意すること。

### 6.2 月末・年度末処理について

バッチ処理パラメータファイル（NBATPRM）の月末フラグ（NBATPRM-MONTHEND-FLG）が'1'の場合のみRPT-004（月次取引明細書）が生成される。同様に年度末フラグ（NBATPRM-YEAREND-FLG）が'1'の場合のみRPT-005（年間取引報告書）が生成される。月末・年度末以外の営業日はRPT-001〜RPT-003のみ生成される。

### 6.3 帳票出力データファイルのレコード形式

帳票出力データファイル（RPTDATA）のレコード長は132バイト（制御情報22バイト＋印刷データ110バイト）。レコード種別（REC-TYPE）により以下の4種類が存在する。

| REC-TYPE | 内容 |
|---------|-----|
| HD | ヘッダレコード（帳票先頭、顧客情報含む） |
| DT | 明細レコード（取引・残高・損益データ） |
| FT | フッタレコード（帳票末尾、集計情報含む） |
| PG | 改ページレコード（ページ区切り） |

---

*END OF DOCUMENT*