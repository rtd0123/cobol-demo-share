//NBAT050  JOB (SECACCT,0050),'RPT OUTPUT',
//             CLASS=B,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=SECOPER,
//             TIME=(120,0),
//             REGION=64M
//*
//*================================================================*
//* JOB     : NBAT050                                              *
//* JOBNAME : 帳票出力処理                                         *
//* SYSTEM  : 証券基幹システム 夜間バッチサブシステム              *
//* AUTHOR  : 田中 一郎  システム開発部 第一開発課                *
//* DATE    : 1993/04/01                                           *
//* SPEC    : SEC-BAT-JD-001-02（第8章 NBAT050詳細）              *
//*           SEC-BAT-FD-005（帳票出力処理 機能設計書）            *
//*                                                                *
//* 処理概要：                                                     *
//*   NBAT040（税務計算処理）正常終了後に起動。                    *
//*   顧客向け各種帳票データを生成し、帳票出力データファイル       *
//*   （RPTDATA）へ統合出力する。                                  *
//*   RPT-001：取引報告書（毎営業日、当日約定発生顧客）            *
//*   RPT-002：残高報告書（毎営業日、保有残高あり顧客）            *
//*   RPT-003：損益計算書（毎営業日、当日売付発生顧客）            *
//*   RPT-004：月次取引明細書（月末フラグ='1'時のみ）              *
//*   RPT-005：年間取引報告書（年度末フラグ='1'時のみ）            *
//*                                                                *
//*   STEP010: 約定ファイルを顧客コード順にソート                  *
//*   STEP020: 顧客有価証券残高ファイルを顧客コード順にソート      *
//*   STEP030: 実現損益計算結果ファイルを顧客コード順にソート      *
//*   STEP040: 帳票出力処理（SECB050）                             *
//*   STEP050: 帳票出力データファイルを本番DSNへコピー             *
//*   STEP060: 異常終了通知（SECB050 ABEND時のみ）                 *
//*                                                                *
//* 先行ジョブ : NBAT040（正常終了後）                             *
//* 後続ジョブ : なし（夜間バッチ最終ジョブ）                      *
//*                                                                *
//* 変更履歴：                                                     *
//*   1993/04/01  田中 一郎  初版作成                              *
//*================================================================*
//*
//*----------------------------------------------------------------*
//* STEP010: 約定ファイル ソート                                   *
//*          顧客コード(1-7)・約定番号(8-17)順                     *
//*----------------------------------------------------------------*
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
//*            RV-002-004: LRECL=100→120に修正（YAKJIN-RECORD実サイズ114B）
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//SYSIN    DD  *
  SORT FIELDS=(1,7,CH,A,8,10,CH,A),
       EQUALS
/*
//*
//*----------------------------------------------------------------*
//* STEP020: 顧客有価証券残高ファイル ソート                       *
//*          顧客コード(1-7)・銘柄コード(8-13)順                   *
//*----------------------------------------------------------------*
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
//*
//*----------------------------------------------------------------*
//* STEP030: 実現損益計算結果ファイル ソート                       *
//*          顧客コード(1-7)・約定番号(8-17)順                     *
//*----------------------------------------------------------------*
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
//*
//*----------------------------------------------------------------*
//* STEP040: 帳票出力処理（SECB050）                               *
//*          STEP010〜STEP030全て正常終了時のみ実行                *
//*          REGION=64M（顧客マスタ100万件・銘柄マスタ5千件分）    *
//*----------------------------------------------------------------*
//STEP040  EXEC PGM=SECB050,REGION=64M,
//             COND=((0,NE,STEP010),(0,NE,STEP020),(0,NE,STEP030))
//STEPLIB  DD  DSN=SEC.NBAT.LOADLIB,DISP=SHR
//SYSOUT   DD  SYSOUT=X
//*    --- 入力ファイル ---
//YAKJIN   DD  DSN=&&YAKJST,
//             DISP=(OLD,DELETE,DELETE)
//CUSTBAL  DD  DSN=&&CUSTBST,
//             DISP=(OLD,DELETE,DELETE)
//PLREAL   DD  DSN=&&PLRST,
//             DISP=(OLD,DELETE,DELETE)
//PLEVAL   DD  DSN=SEC.NBAT.PLEVAL.D&PROCDT,
//             DISP=SHR
//COMREAL  DD  DSN=SEC.NBAT.COMREAL.D&PROCDT,
//             DISP=SHR
//TAXREAL  DD  DSN=SEC.NBAT.TAXREAL.D&PROCDT,
//             DISP=SHR
//PLCUM    DD  DSN=SEC.NBAT.PLCUM,
//             DISP=SHR
//WITHCUMY DD  DSN=SEC.NBAT.WITHCUMY,
//             DISP=SHR
//CUSTMST  DD  DSN=SEC.MAST.CUSTMST,
//             DISP=SHR
//STKMST   DD  DSN=SEC.MAST.STKMST,
//             DISP=SHR
//NBATPRM  DD  DSN=SEC.NBAT.PRMFILE,
//             DISP=SHR
//*    --- 出力ファイル ---
//RPTDATA  DD  DSN=&&RPTDATAWK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(100,50),RLSE),
//             DCB=(RECFM=FB,LRECL=132,BLKSIZE=6468)
//RPTERR   DD  DSN=SEC.NBAT.RPTERR.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//NBAT050L DD  DSN=SEC.NBAT.LOG.NBAT050.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=133,BLKSIZE=5985)
//*    --- ワークファイル ---
//RPT001WRK DD  DSN=&&RPT001WK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(50,25),RLSE),
//             DCB=(RECFM=FB,LRECL=132,BLKSIZE=6468)
//RPT002WRK DD  DSN=&&RPT002WK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(50,25),RLSE),
//             DCB=(RECFM=FB,LRECL=132,BLKSIZE=6468)
//RPT003WRK DD  DSN=&&RPT003WK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(30,15),RLSE),
//             DCB=(RECFM=FB,LRECL=132,BLKSIZE=6468)
//RPT004WRK DD  DSN=&&RPT004WK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=132,BLKSIZE=6468)
//RPT005WRK DD  DSN=&&RPT005WK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(10,5),RLSE),
//             DCB=(RECFM=FB,LRECL=132,BLKSIZE=6468)
//*
//*----------------------------------------------------------------*
//* STEP050: 帳票出力データファイルを本番DSNへコピー               *
//*          SECB050正常終了（RC<=8）時のみ実行                    *
//*----------------------------------------------------------------*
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
//*
//*----------------------------------------------------------------*
//* STEP060: 異常終了通知（SECB050 ABEND時のみ）                   *
//*          SECB050 RC=16 時のみ実行                              *
//*          RV-002-002: COND=(16,EQ)→(16,NE)に修正               *
//*          (16,EQ,STEP040)は「RC=16の場合スキップ」の意味のため  *
//*          正しくは(16,NE,STEP040)「RC=16でない場合スキップ」    *
//*----------------------------------------------------------------*
//STEP060  EXEC PGM=IEFBR14,REGION=1M,
//             COND=(16,NE,STEP040)
//SYSOUT   DD  SYSOUT=X
//*
//*================================================================*
//* END OF JOB NBAT050                                             *
//*================================================================*