//NBAT030  JOB (SECACCT,0030),'COMMISSION CALC',
//             CLASS=B,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=SECOPER,
//             TIME=(60,0),
//             REGION=16M
//*
//*================================================================*
//* JOB     : NBAT030                                              *
//* JOBNAME : 手数料計算処理                                       *
//* SYSTEM  : 証券基幹システム 夜間バッチサブシステム              *
//* AUTHOR  : 田中 一郎  システム開発部 第一開発課                *
//* DATE    : 1993/04/01                                           *
//* SPEC    : SEC-BAT-JD-001-02（第6章 NBAT030詳細）              *
//*           SEC-BAT-FD-003（手数料計算処理 機能設計書）          *
//*                                                                *
//* 処理概要：                                                     *
//*   NBAT020（損益計算処理）正常終了後に起動。                    *
//*   約定情報ファイルを入力とし、大蔵省令第60号に基づく手数料     *
//*   計算を行い、手数料計算結果ファイルおよび手数料集計ファイル   *
//*   を出力する。消費税（3%）を加算した手数料合計額および         *
//*   受渡金額を算出し、約定情報ファイルの計算済みフラグを更新。   *
//*   STEP010: 約定ファイルを顧客コード・約定番号順にソート        *
//*   STEP020: 手数料計算処理（SECB030）                           *
//*   STEP030: 手数料計算結果ファイルを本番DSNへコピー             *
//*   STEP040: 手数料集計ファイルを本番DSNへコピー                 *
//*   STEP050: 異常終了通知（SECB030 ABEND時のみ）                 *
//*                                                                *
//* 先行ジョブ : NBAT020（正常終了後）                             *
//* 後続ジョブ : NBAT040（手数料計算正常終了後）                   *
//*                                                                *
//* 変更履歴：                                                     *
//*   1993/04/01  田中 一郎  初版作成                              *
//*================================================================*
//*
//*----------------------------------------------------------------*
//* STEP010: 約定ファイル ソート                                   *
//*          顧客コード(1-7)・約定番号(8-17)順                     *
//*          ※ 手数料計算未済（COMM-CALC-FLG=0）の確定約定のみ    *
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
//*
//*----------------------------------------------------------------*
//* STEP020: 手数料計算処理（SECB030）                             *
//*          STEP010正常終了時のみ実行                             *
//*----------------------------------------------------------------*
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
//*
//*----------------------------------------------------------------*
//* STEP030: 手数料計算結果ファイルを本番DSNへコピー               *
//*          SECB030正常終了（RC<=8）時のみ実行                    *
//*----------------------------------------------------------------*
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
//*
//*----------------------------------------------------------------*
//* STEP040: 手数料集計ファイルを本番DSNへコピー                   *
//*          SECB030正常終了（RC<=8）時のみ実行                    *
//*----------------------------------------------------------------*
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
//*
//*----------------------------------------------------------------*
//* STEP050: 異常終了通知（SECB030 ABEND時のみ）                   *
//*          SECB030 RC=16 時のみ実行                              *
//*----------------------------------------------------------------*
//STEP050  EXEC PGM=IEFBR14,REGION=1M,
//             COND=(16,EQ,STEP020)
//SYSOUT   DD  SYSOUT=X
//*
//*================================================================*
//* END OF JOB NBAT030                                             *
//*================================================================*