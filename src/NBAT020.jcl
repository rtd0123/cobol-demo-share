//NBAT020  JOB (SECACCT,0020),'PL CALCULATION',
//             CLASS=B,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=SECOPER,
//             TIME=(120,0),
//             REGION=16M
//*
//*================================================================*
//* JOB     : NBAT020                                              *
//* JOBNAME : 損益計算処理                                         *
//* SYSTEM  : 証券基幹システム 夜間バッチサブシステム              *
//* AUTHOR  : 田中 一郎  システム開発部 第一開発課                *
//* DATE    : 1990/04/01                                           *
//* SPEC    : SEC-BAT-JD-001-02（第5章 NBAT020詳細）              *
//*           SEC-BAT-FD-002（損益計算処理 機能設計書）            *
//*                                                                *
//* 処理概要：                                                     *
//*   NBAT010（残高更新処理）正常終了後に起動。                    *
//*   顧客の実現損益・評価損益を計算し、月次・年次累計ファイルを   *
//*   更新する。月末・年度末には確定処理（DB2登録・ゼロクリア）    *
//*   を実行する。                                                 *
//*   STEP010: 約定ファイルを顧客コード・銘柄コード順にソート      *
//*   STEP020: 損益計算処理（SECB020）                             *
//*   STEP030: 実現損益結果ファイルを本番DSNへコピー               *
//*   STEP040: 評価損益結果ファイルを本番DSNへコピー               *
//*   STEP050: ワークファイル削除                                  *
//*                                                                *
//* 先行ジョブ : NBAT010（正常終了後）                             *
//* 後続ジョブ : NBAT040（損益計算正常終了後）                     *
//*                                                                *
//* 変更履歴：                                                     *
//*   1990/04/01  田中 一郎  初版作成                              *
//*================================================================*
//*
//*----------------------------------------------------------------*
//* STEP010: 約定ファイル ソート                                   *
//*          顧客コード(1-7)・銘柄コード(34-39)・受渡日(26-33)順  *
//*          ※ 売付約定（売買区分=2）のみ抽出                     *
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
//SORTOUT  DD  DSN=&&YAKSWRK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=200,BLKSIZE=6000)
//SYSIN    DD  *
  SORT FIELDS=(1,7,CH,A,34,6,CH,A,26,8,CH,A),
       EQUALS
  INCLUDE COND=(40,1,CH,EQ,C'2',AND,
                41,1,CH,EQ,C'1',AND,
                97,1,CH,EQ,C'1')
/*
//*
//*----------------------------------------------------------------*
//* STEP020: 損益計算処理（SECB020）                               *
//*          STEP010正常終了時のみ実行                             *
//*----------------------------------------------------------------*
//STEP020  EXEC PGM=SECB020,REGION=16M,
//             COND=(0,NE,STEP010)
//STEPLIB  DD  DSN=SEC.NBAT.LOADLIB,DISP=SHR
//SYSOUT   DD  SYSOUT=X
//*    --- 入力ファイル ---
//YAKJIN   DD  DSN=&&YAKSWRK,
//             DISP=(OLD,DELETE,DELETE)
//CUSTBAL  DD  DSN=SEC.NBAT.CUSTBAL.D&PROCDT,
//             DISP=SHR
//STKMST   DD  DSN=SEC.MAST.STKMST,
//             DISP=SHR
//JIKAMST  DD  DSN=SEC.NBAT.JIKAMST.D&PROCDT,
//             DISP=SHR
//NBATPRM  DD  DSN=SEC.NBAT.PRMFILE,
//             DISP=SHR
//*    --- 入出力ファイル ---
//PLCUM    DD  DSN=SEC.NBAT.PLCUM,
//             DISP=SHR
//PLCUMY   DD  DSN=SEC.NBAT.PLCUMY,
//             DISP=SHR
//CUSTBALO DD  DSN=SEC.NBAT.CUSTBAL.D&PROCDT,
//             DISP=SHR
//*    --- 出力ファイル ---
//PLREAL   DD  DSN=&&PLREALWK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(10,5),RLSE),
//             DCB=(RECFM=FB,LRECL=200,BLKSIZE=6000)
//PLEVAL   DD  DSN=&&PLEVALWK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(30,10),RLSE),
//             DCB=(RECFM=FB,LRECL=200,BLKSIZE=6000)
//PLERR    DD  DSN=SEC.NBAT.PLERR.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//PLWARN   DD  DSN=SEC.NBAT.PLWARN.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//NBAT020L DD  DSN=SEC.NBAT.LOG.NBAT020.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=133,BLKSIZE=5985)
//*    --- ワークファイル ---
//YAKSWRK  DD  DSN=&&YAKSWK1,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=80,BLKSIZE=6400)
//YAKSWK2  DD  DSN=&&YAKSWK2,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(10,5),RLSE),
//             DCB=(RECFM=FB,LRECL=80,BLKSIZE=6400)
//*    --- DB2 プラン ---
//DSNDB    DD  DSN=DSN.DBRMLIB,DISP=SHR
//*
//*----------------------------------------------------------------*
//* STEP030: 実現損益結果ファイルを本番DSNへコピー                 *
//*          SECB020正常終了（RC<=8）時のみ実行                    *
//*----------------------------------------------------------------*
//STEP030  EXEC PGM=IEBGENER,REGION=2M,
//             COND=((0,NE,STEP010),(8,LT,STEP020))
//SYSOUT   DD  SYSOUT=X
//SYSPRINT DD  SYSOUT=X
//SYSUT1   DD  DSN=&&PLREALWK,
//             DISP=(OLD,DELETE,DELETE)
//SYSUT2   DD  DSN=SEC.NBAT.PLREAL.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(10,5),RLSE),
//             DCB=(RECFM=FB,LRECL=200,BLKSIZE=6000)
//SYSIN    DD  DUMMY
//*
//*----------------------------------------------------------------*
//* STEP040: 評価損益結果ファイルを本番DSNへコピー                 *
//*          SECB020正常終了（RC<=8）時のみ実行                    *
//*----------------------------------------------------------------*
//STEP040  EXEC PGM=IEBGENER,REGION=2M,
//             COND=((0,NE,STEP010),(8,LT,STEP020))
//SYSOUT   DD  SYSOUT=X
//SYSPRINT DD  SYSOUT=X
//SYSUT1   DD  DSN=&&PLEVALWK,
//             DISP=(OLD,DELETE,DELETE)
//SYSUT2   DD  DSN=SEC.NBAT.PLEVAL.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(30,10),RLSE),
//             DCB=(RECFM=FB,LRECL=200,BLKSIZE=6000)
//SYSIN    DD  DUMMY
//*
//*----------------------------------------------------------------*
//* STEP050: ジョブログ出力・完了通知                              *
//*          SECB020異常終了（RC=16）時のみ実行（エラー通知用）    *
//*----------------------------------------------------------------*
//STEP050  EXEC PGM=IEFBR14,REGION=1M,
//             COND=(16,EQ,STEP020)
//SYSOUT   DD  SYSOUT=X
//*
//*================================================================*
//* END OF JOB NBAT020                                             *
//*================================================================*