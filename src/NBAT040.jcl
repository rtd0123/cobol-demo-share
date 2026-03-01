//NBAT040  JOB (SECACCT,0040),'TAX CALC',
//             CLASS=B,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=SECOPER,
//             TIME=(60,0),
//             REGION=32M
//*
//*================================================================*
//* JOB     : NBAT040                                              *
//* JOBNAME : 税務計算処理                                         *
//* SYSTEM  : 証券基幹システム 夜間バッチサブシステム              *
//* AUTHOR  : 田中 一郎  システム開発部 第一開発課                *
//* DATE    : 1993/04/01                                           *
//* SPEC    : SEC-BAT-JD-001-02（第7章 NBAT040詳細）              *
//*           SEC-BAT-FD-004（税務計算処理 機能設計書）            *
//*                                                                *
//* 処理概要：                                                     *
//*   NBAT020（損益計算処理）およびNBAT030（手数料計算処理）の     *
//*   両方が正常終了後に起動。                                     *
//*   租税特別措置法第37条の11に基づく有価証券譲渡益税の源泉       *
//*   徴収税額を計算する。源泉徴収選択口座（口座種別='2'）の       *
//*   顧客のみを対象とし、売付約定金額の0.3%を源泉徴収税額と      *
//*   して計算する。                                               *
//*   STEP010: 手数料計算結果ファイルを顧客コード順にソート        *
//*   STEP020: 実現損益計算結果ファイルを顧客コード順にソート      *
//*   STEP030: 税務計算処理（SECB040）                             *
//*   STEP040: 税務計算結果ファイルを本番DSNへコピー               *
//*   STEP050: 異常終了通知（SECB040 ABEND時のみ）                 *
//*                                                                *
//* 先行ジョブ : NBAT020（正常終了後）                             *
//*             NBAT030（正常終了後）                              *
//* 後続ジョブ : NBAT050（税務計算正常終了後）                     *
//*                                                                *
//* 変更履歴：                                                     *
//*   1993/04/01  田中 一郎  初版作成                              *
//*================================================================*
//*
//*----------------------------------------------------------------*
//* STEP010: 手数料計算結果ファイル ソート                         *
//*          顧客コード(1-7)・約定番号(8-17)順                     *
//*          ※ 売付約定（SELL-BUY-KBN='2'）のみ抽出              *
//*----------------------------------------------------------------*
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
//*
//*----------------------------------------------------------------*
//* STEP020: 実現損益計算結果ファイル ソート                       *
//*          顧客コード(1-7)・約定番号(8-17)順                     *
//*----------------------------------------------------------------*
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
//*
//*----------------------------------------------------------------*
//* STEP030: 税務計算処理（SECB040）                               *
//*          STEP010・STEP020両方正常終了時のみ実行                *
//*          REGION=32M（源泉徴収選択口座テーブル50万件分確保）    *
//*----------------------------------------------------------------*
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
//*
//*----------------------------------------------------------------*
//* STEP040: 税務計算結果ファイルを本番DSNへコピー                 *
//*          SECB040正常終了（RC<=8）時のみ実行                    *
//*----------------------------------------------------------------*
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
//*
//*----------------------------------------------------------------*
//* STEP050: 異常終了通知（SECB040 ABEND時のみ）                   *
//*          SECB040 RC=16 時のみ実行                              *
//*----------------------------------------------------------------*
//STEP050  EXEC PGM=IEFBR14,REGION=1M,
//             COND=(16,EQ,STEP030)
//SYSOUT   DD  SYSOUT=X
//*
//*================================================================*
//* END OF JOB NBAT040                                             *
//*================================================================*