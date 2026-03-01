//NBAT010  JOB (SECACCT,0010),'BALANCE UPDATE',
//             CLASS=B,MSGCLASS=X,MSGLEVEL=(1,1),
//             NOTIFY=SECOPER,
//             TIME=(90,0),
//             REGION=8M
//*
//*================================================================*
//* JOB     : NBAT010                                              *
//* JOBNAME : 残高更新処理                                         *
//* SYSTEM  : 証券基幹システム 夜間バッチサブシステム              *
//* AUTHOR  : 田中 一郎  システム開発部 第一開発課                *
//* DATE    : 1990/04/01                                           *
//* SPEC    : SEC-BAT-JD-001-02（第5章 NBAT010詳細）              *
//*           SEC-BAT-FD-001（残高更新処理 機能設計書）            *
//*                                                                *
//* 処理概要：                                                     *
//*   当日受渡分の約定データをもとに顧客有価証券残高・現金残高を   *
//*   更新・確定させる夜間バッチ処理。                             *
//*   STEP010: 約定ファイルを顧客コード・銘柄コード順にソート      *
//*   STEP020: 前日残高ファイルを顧客コード・銘柄コード順にソート  *
//*   STEP030: 残高更新処理（SECB010）                             *
//*   STEP040: 更新後残高ファイルを本番DSNへコピー                 *
//*   STEP050: ワークファイル削除                                  *
//*                                                                *
//* 先行ジョブ : NBAT001（正常終了後）                             *
//* 後続ジョブ : NBAT020、NBAT030（並列起動）                      *
//*                                                                *
//* 変更履歴：                                                     *
//*   1990/04/01  田中 一郎  初版作成                              *
//*================================================================*
//*
//*----------------------------------------------------------------*
//* STEP010: 約定ファイル ソート                                   *
//*          顧客コード(1-7)・銘柄コード(79-84)・受渡日(17-24)順  *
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
//SORTOUT  DD  DSN=&&YAKWRK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=200,BLKSIZE=6000)
//SYSIN    DD  *
  SORT FIELDS=(1,7,CH,A,79,6,CH,A,17,8,CH,A),
       EQUALS
/*
//*
//*----------------------------------------------------------------*
//* STEP020: 前日残高ファイル ソート                               *
//*          顧客コード(1-7)・銘柄コード(8-13)順                   *
//*----------------------------------------------------------------*
//STEP020  EXEC PGM=SORT,REGION=4M,
//             PARM='CORE=MAX'
//STEPLIB  DD  DSN=SYS1.SORTLIB,DISP=SHR
//SYSOUT   DD  SYSOUT=X
//SORTWK01 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTWK02 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTWK03 DD  UNIT=SYSDA,SPACE=(CYL,(10,5))
//SORTIN   DD  DSN=SEC.NBAT.CUSTBAL.D&PROCDT,
//             DISP=SHR
//SORTOUT  DD  DSN=&&BALWRK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(30,10),RLSE),
//             DCB=(RECFM=FB,LRECL=160,BLKSIZE=6400)
//SYSIN    DD  *
  SORT FIELDS=(1,7,CH,A,8,6,CH,A),
       EQUALS
/*
//*
//*----------------------------------------------------------------*
//* STEP030: 残高更新処理（SECB010）                               *
//*----------------------------------------------------------------*
//STEP030  EXEC PGM=SECB010,REGION=8M,
//             COND=(0,NE,STEP010),(0,NE,STEP020)
//STEPLIB  DD  DSN=SEC.NBAT.LOADLIB,DISP=SHR
//SYSOUT   DD  SYSOUT=X
//*    --- 入力ファイル ---
//YAKJIN   DD  DSN=&&YAKWRK,
//             DISP=(OLD,DELETE,DELETE)
//CUSTBAL  DD  DSN=&&BALWRK,
//             DISP=(OLD,DELETE,DELETE)
//CUSTCSH  DD  DSN=SEC.NBAT.CUSTCSH.D&PROCDT,
//             DISP=SHR
//STKMST   DD  DSN=SEC.MAST.STKMST,
//             DISP=SHR
//CUSTMST  DD  DSN=SEC.MAST.CUSTMST,
//             DISP=SHR
//NBATPRM  DD  DSN=SEC.NBAT.PRMFILE,
//             DISP=SHR
//*    --- 出力ファイル ---
//CUSTBALO DD  DSN=&&BALNEW,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(30,10),RLSE),
//             DCB=(RECFM=FB,LRECL=160,BLKSIZE=6400)
//CUSTCSHO DD  DSN=&&CSHNEW,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(10,5),RLSE),
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//BALKERR  DD  DSN=SEC.NBAT.BALKERR.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(5,2),RLSE),
//             DCB=(RECFM=FB,LRECL=200,BLKSIZE=6000)
//CSHWARN  DD  DSN=SEC.NBAT.CSHWARN.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=100,BLKSIZE=6000)
//NBAT010L DD  DSN=SEC.NBAT.LOG.NBAT010.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(2,1),RLSE),
//             DCB=(RECFM=FB,LRECL=133,BLKSIZE=5985)
//*    --- ワークファイル ---
//BALKWRK  DD  DSN=&&BALKWRK,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(30,10),RLSE),
//             DCB=(RECFM=FB,LRECL=160,BLKSIZE=6400)
//BALKWK2  DD  DSN=&&BALKWK2,
//             DISP=(NEW,PASS,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(20,10),RLSE),
//             DCB=(RECFM=FB,LRECL=100,BLKSIZE=6000)
//*    --- DB2 プラン ---
//DSNDB    DD  DSN=DSN.DBRMLIB,DISP=SHR
//*
//*----------------------------------------------------------------*
//* STEP040: 更新後残高ファイルを本番DSNへコピー                   *
//*          STEP030 RC=4以下の場合実行（RC=0,4で実行）            *
//*          RV-001-008: コメントをCOND条件の実際の動作に合わせ修正*
//*----------------------------------------------------------------*
//STEP040  EXEC PGM=IEBGENER,REGION=2M,
//             COND=((0,NE,STEP010),(0,NE,STEP020),(4,LT,STEP030))
//SYSOUT   DD  SYSOUT=X
//SYSPRINT DD  SYSOUT=X
//*    --- 有価証券残高ファイル更新 ---
//*    RV-002-003: DSNをSEC.NBAT.CUSTBALに修正（日付サフィックスなし）
//*    JCL設計書(SEC-BAT-CD-005)第4章定義に合わせる
//SYSUT1   DD  DSN=&&BALNEW,
//             DISP=(OLD,DELETE,DELETE)
//SYSUT2   DD  DSN=SEC.NBAT.CUSTBAL,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(30,10),RLSE),
//             DCB=(RECFM=FB,LRECL=160,BLKSIZE=6400)
//SYSIN    DD  DUMMY
//*
//*----------------------------------------------------------------*
//* STEP041: 現金残高ファイル更新                                   *
//*          STEP030 RC=4以下の場合実行（RC=0,4で実行）            *
//*----------------------------------------------------------------*
//STEP041  EXEC PGM=IEBGENER,REGION=2M,
//             COND=((0,NE,STEP010),(0,NE,STEP020),(4,LT,STEP030))
//SYSOUT   DD  SYSOUT=X
//SYSPRINT DD  SYSOUT=X
//*    --- 現金残高ファイル更新 ---
//SYSUT1   DD  DSN=&&CSHNEW,
//             DISP=(OLD,DELETE,DELETE)
//SYSUT2   DD  DSN=SEC.NBAT.CUSTCSH.D&PROCDT,
//             DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,
//             SPACE=(CYL,(10,5),RLSE),
//             DCB=(RECFM=FB,LRECL=120,BLKSIZE=6000)
//SYSIN    DD  DUMMY
//*
//*----------------------------------------------------------------*
//* STEP050: ジョブログ出力・完了通知                              *
//*----------------------------------------------------------------*
//STEP050  EXEC PGM=IEFBR14,REGION=1M,
//             COND=(16,EQ,STEP030)
//SYSOUT   DD  SYSOUT=X
//*
//*================================================================*
//* END OF JOB NBAT010                                             *
//*================================================================*