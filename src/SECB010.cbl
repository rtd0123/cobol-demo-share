      *================================================================*
      * PROGRAM-ID : SECB010                                           *
      * PROGRAM    : 残高更新処理                                      *
      * SYSTEM     : 証券基幹システム 夜間バッチサブシステム            *
      * AUTHOR     : 田中 一郎  システム開発部 第一開発課              *
      * DATE       : 1990/04/01                                        *
      * SPEC       : SEC-BAT-FD-001（第1〜3分冊）                      *
      * JOB        : NBAT010                                           *
      *                                                                *
      * 処理概要：                                                      *
      *   毎営業日の夜間バッチにおいて、当日受渡分の約定データをもとに  *
      *   顧客の有価証券残高および現金残高を更新・確定させる処理。      *
      *   前日残高ファイル（CUSTBAL）を当日付に繰り越し、              *
      *   約定ファイル（YAKJIN）の当日受渡分を顧客コード・銘柄コード   *
      *   単位に集計して残高に加減算する。                              *
      *   残高マイナスエラー（E201）発生時はエラーファイル（BALKERR）  *
      *   に書き出して処理を継続するが、エラー件数が100件を超えた場合  *
      *   は処理を中断する。                                            *
      *   現金残高不足（E203）は警告として記録し処理を継続する。        *
      *                                                                *
      * 変更履歴：                                                      *
      *   1990/04/01  田中 一郎  初版作成                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID.    SECB010.
      *
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-370.
       OBJECT-COMPUTER. IBM-370.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
      *    --- 入力ファイル ---
           SELECT YAKJIN   ASSIGN TO YAKJIN
                           FILE STATUS IS WS-YAKJIN-STATUS.
           SELECT CUSTBAL  ASSIGN TO CUSTBAL
                           FILE STATUS IS WS-CUSTBAL-STATUS.
           SELECT CUSTCSH  ASSIGN TO CUSTCSH
                           FILE STATUS IS WS-CUSTCSH-STATUS.
           SELECT STKMST   ASSIGN TO STKMST
                           FILE STATUS IS WS-STKMST-STATUS.
           SELECT CUSTMST  ASSIGN TO CUSTMST
                           FILE STATUS IS WS-CUSTMST-STATUS.
           SELECT NBATPRM  ASSIGN TO NBATPRM
                           FILE STATUS IS WS-NBATPRM-STATUS.
      *    --- 出力ファイル ---
           SELECT CUSTBALO ASSIGN TO CUSTBALO
                           FILE STATUS IS WS-CUSTBALO-STATUS.
           SELECT CUSTCSHO ASSIGN TO CUSTCSHO
                           FILE STATUS IS WS-CUSTCSHO-STATUS.
           SELECT BALKERR  ASSIGN TO BALKERR
                           FILE STATUS IS WS-BALKERR-STATUS.
           SELECT CSHWARN  ASSIGN TO CSHWARN
                           FILE STATUS IS WS-CSHWARN-STATUS.
           SELECT NBAT010L ASSIGN TO NBAT010L
                           FILE STATUS IS WS-NBAT010L-STATUS.
      *    --- ワークファイル ---
           SELECT BALKWRK  ASSIGN TO BALKWRK
                           FILE STATUS IS WS-BALKWRK-STATUS.
           SELECT BALKWK2  ASSIGN TO BALKWK2
                           FILE STATUS IS WS-BALKWK2-STATUS.
      *
       DATA DIVISION.
       FILE SECTION.
      *----------------------------------------------------------------*
      *  約定ファイル（YAKJIN）  SEC-BAT-LD-001  200バイト FB          *
      *----------------------------------------------------------------*
       FD  YAKJIN
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 200 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  YAKJIN-RECORD.
           05  YAKJIN-CUST-CODE      PIC X(7).
           05  YAKJIN-EXEC-NO        PIC X(10).
           05  YAKJIN-EXEC-DATE      PIC 9(8).
           05  YAKJIN-DELIV-DATE     PIC 9(8).
           05  YAKJIN-STK-CODE       PIC X(6).
           05  YAKJIN-BUYSELL-KBN    PIC X(1).
               88  YAKJIN-BUY                  VALUE '1'.
               88  YAKJIN-SELL                 VALUE '2'.
           05  YAKJIN-TRADE-KBN      PIC X(1).
               88  YAKJIN-GENBUTSU             VALUE '1'.
           05  YAKJIN-EXEC-QTY       PIC S9(7)  COMP-3.
           05  YAKJIN-EXEC-PRICE     PIC S9(7)V99 COMP-3.
           05  YAKJIN-EXEC-AMT       PIC S9(12) COMP-3.
           05  YAKJIN-FEE-AMT        PIC S9(9)  COMP-3.
           05  YAKJIN-TAX-AMT        PIC S9(6)  COMP-3.
           05  YAKJIN-DELIV-AMT      PIC S9(12) COMP-3.
           05  YAKJIN-EXEC-STATUS    PIC X(1).
           05  YAKJIN-FEE-CALC-FLG   PIC X(1).
           05  YAKJIN-MARKET-KBN     PIC X(1).
           05  YAKJIN-ACCT-KBN       PIC X(1).
           05  YAKJIN-ORDER-NO       PIC X(10).
           05  YAKJIN-STAFF-CODE     PIC X(5).
           05  YAKJIN-BRANCH-CODE    PIC X(3).
           05  YAKJIN-INPUT-DTTM     PIC 9(14).
           05  YAKJIN-UPD-DTTM       PIC 9(14).
           05  YAKJIN-CANCEL-RSN     PIC X(2).
           05  YAKJIN-ORG-EXEC-NO    PIC X(10).
           05  FILLER                PIC X(42).
      *----------------------------------------------------------------*
      *  顧客有価証券残高ファイル（CUSTBAL）  SEC-BAT-LD-002  160バイト*
      *----------------------------------------------------------------*
       FD  CUSTBAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 160 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  CUSTBAL-RECORD.
           05  CUSTBAL-CUST-CODE     PIC X(7).
           05  CUSTBAL-STK-CODE      PIC X(6).
           05  CUSTBAL-BASE-DATE     PIC 9(8).
           05  CUSTBAL-HOLD-QTY      PIC S9(9)  COMP-3.
           05  CUSTBAL-UNIT-PRICE    PIC S9(9)V99 COMP-3.
           05  CUSTBAL-EXEC-AMT      PIC S9(12) COMP-3.
           05  CUSTBAL-EVAL-PRICE    PIC S9(9)V99 COMP-3.
           05  CUSTBAL-EVAL-AMT      PIC S9(12) COMP-3.
           05  CUSTBAL-EVAL-PL       PIC S9(12) COMP-3.
           05  CUSTBAL-EVAL-PL-KBN   PIC X(1).
           05  CUSTBAL-PRICE-STATUS  PIC X(1).
           05  CUSTBAL-EVAL-DATE     PIC 9(8).
           05  CUSTBAL-PREV-HOLD-QTY PIC S9(9)  COMP-3.
           05  CUSTBAL-PREV-UNIT-PRC PIC S9(9)V99 COMP-3.
           05  CUSTBAL-PREV-EVAL-PRC PIC S9(9)V99 COMP-3.
           05  CUSTBAL-ACCT-KBN      PIC X(1).
           05  CUSTBAL-MARKET-KBN    PIC X(1).
           05  CUSTBAL-CREATE-DATE   PIC 9(8).
           05  CUSTBAL-UPD-DATE      PIC 9(8).
           05  CUSTBAL-UPD-PGMID     PIC X(7).
           05  FILLER                PIC X(6).
      *----------------------------------------------------------------*
      *  顧客現金残高ファイル（CUSTCSH）  120バイト FB                  *
      *----------------------------------------------------------------*
       FD  CUSTCSH
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  CUSTCSH-RECORD.
           05  CUSTCSH-CUST-CODE     PIC X(7).
           05  CUSTCSH-BASE-DATE     PIC 9(8).
           05  CUSTCSH-CASH-BAL      PIC S9(15) COMP-3.
           05  CUSTCSH-PREV-CASH-BAL PIC S9(15) COMP-3.
           05  CUSTCSH-ACCT-KBN      PIC X(1).
           05  CUSTCSH-CREATE-DATE   PIC 9(8).
           05  CUSTCSH-UPD-DATE      PIC 9(8).
           05  CUSTCSH-UPD-PGMID     PIC X(7).
           05  FILLER                PIC X(57).
      *----------------------------------------------------------------*
      *  銘柄マスタファイル（STKMST）  80バイト FB                      *
      *----------------------------------------------------------------*
       FD  STKMST
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  STKMST-RECORD.
           05  STKMST-STK-CODE       PIC X(6).
           05  STKMST-STK-NAME       PIC X(20).
           05  STKMST-MARKET-KBN     PIC X(1).
           05  STKMST-UNIT-QTY       PIC S9(7)  COMP-3.
           05  STKMST-LIST-KBN       PIC X(1).
               88  STKMST-LISTED               VALUE '1'.
               88  STKMST-DELISTED             VALUE '9'.
           05  FILLER                PIC X(45).
      *----------------------------------------------------------------*
      *  顧客マスタファイル（CUSTMST）  100バイト FB                    *
      *----------------------------------------------------------------*
       FD  CUSTMST
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 100 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  CUSTMST-RECORD.
           05  CUSTMST-CUST-CODE     PIC X(7).
           05  CUSTMST-CUST-NAME     PIC X(20).
           05  CUSTMST-ACCT-KBN      PIC X(1).
           05  CUSTMST-BRANCH-CODE   PIC X(3).
           05  FILLER                PIC X(69).
      *----------------------------------------------------------------*
      *  夜間バッチパラメータファイル（NBATPRM）  80バイト FB           *
      *----------------------------------------------------------------*
       FD  NBATPRM
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  NBATPRM-RECORD.
           05  NBATPRM-PROC-DATE     PIC 9(8).
           05  NBATPRM-PREV-DATE     PIC 9(8).
           05  NBATPRM-BIZDAY-FLG    PIC X(1).
               88  NBATPRM-BIZDAY              VALUE '1'.
               88  NBATPRM-HOLIDAY             VALUE '0'.
           05  NBATPRM-MONTHEND-FLG  PIC X(1).
               88  NBATPRM-MONTHEND            VALUE '1'.
           05  NBATPRM-YEAREND-FLG   PIC X(1).
               88  NBATPRM-YEAREND             VALUE '1'.
           05  FILLER                PIC X(61).
      *----------------------------------------------------------------*
      *  顧客有価証券残高ファイル（CUSTBALO）  160バイト FB             *
      *----------------------------------------------------------------*
       FD  CUSTBALO
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 160 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  CUSTBALO-RECORD.
           05  CUSTBALO-CUST-CODE    PIC X(7).
           05  CUSTBALO-STK-CODE     PIC X(6).
           05  CUSTBALO-BASE-DATE    PIC 9(8).
           05  CUSTBALO-HOLD-QTY     PIC S9(9)  COMP-3.
           05  CUSTBALO-UNIT-PRICE   PIC S9(9)V99 COMP-3.
           05  CUSTBALO-EXEC-AMT     PIC S9(12) COMP-3.
           05  CUSTBALO-EVAL-PRICE   PIC S9(9)V99 COMP-3.
           05  CUSTBALO-EVAL-AMT     PIC S9(12) COMP-3.
           05  CUSTBALO-EVAL-PL      PIC S9(12) COMP-3.
           05  CUSTBALO-EVAL-PL-KBN  PIC X(1).
           05  CUSTBALO-PRICE-STATUS PIC X(1).
           05  CUSTBALO-EVAL-DATE    PIC 9(8).
           05  CUSTBALO-PREV-HOLD-QTY PIC S9(9) COMP-3.
           05  CUSTBALO-PREV-UNIT-PRC PIC S9(9)V99 COMP-3.
           05  CUSTBALO-PREV-EVAL-PRC PIC S9(9)V99 COMP-3.
           05  CUSTBALO-ACCT-KBN     PIC X(1).
           05  CUSTBALO-MARKET-KBN   PIC X(1).
           05  CUSTBALO-CREATE-DATE  PIC 9(8).
           05  CUSTBALO-UPD-DATE     PIC 9(8).
           05  CUSTBALO-UPD-PGMID    PIC X(7).
           05  FILLER                PIC X(6).
      *----------------------------------------------------------------*
      *  顧客現金残高ファイル（CUSTCSHO）  120バイト FB                 *
      *----------------------------------------------------------------*
       FD  CUSTCSHO
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  CUSTCSHO-RECORD.
           05  CUSTCSHO-CUST-CODE    PIC X(7).
           05  CUSTCSHO-BASE-DATE    PIC 9(8).
           05  CUSTCSHO-CASH-BAL     PIC S9(15) COMP-3.
           05  CUSTCSHO-PREV-CASH-BAL PIC S9(15) COMP-3.
           05  CUSTCSHO-ACCT-KBN     PIC X(1).
           05  CUSTCSHO-CREATE-DATE  PIC 9(8).
           05  CUSTCSHO-UPD-DATE     PIC 9(8).
           05  CUSTCSHO-UPD-PGMID    PIC X(7).
           05  FILLER                PIC X(57).
      *----------------------------------------------------------------*
      *  残高更新エラーファイル（BALKERR）  200バイト FB                *
      *----------------------------------------------------------------*
       FD  BALKERR
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 200 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  BALKERR-RECORD.
           05  BALKERR-ERR-CODE      PIC X(4).
           05  BALKERR-PROC-DATE     PIC 9(8).
           05  BALKERR-CUST-CODE     PIC X(7).
           05  BALKERR-STK-CODE      PIC X(6).
           05  BALKERR-PREV-HOLD-QTY PIC S9(9)  COMP-3.
           05  BALKERR-BUY-QTY       PIC S9(9)  COMP-3.
           05  BALKERR-SELL-QTY      PIC S9(9)  COMP-3.
           05  BALKERR-CALC-HOLD-QTY PIC S9(9)  COMP-3.
           05  FILLER                PIC X(154).
      *----------------------------------------------------------------*
      *  現金残高不足警告ファイル（CSHWARN）  100バイト FB              *
      *----------------------------------------------------------------*
       FD  CSHWARN
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 100 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  CSHWARN-RECORD.
           05  CSHWARN-WARN-CODE     PIC X(4).
           05  CSHWARN-PROC-DATE     PIC 9(8).
           05  CSHWARN-CUST-CODE     PIC X(7).
           05  CSHWARN-PREV-CASH-BAL PIC S9(15) COMP-3.
           05  CSHWARN-NEW-CASH-BAL  PIC S9(15) COMP-3.
           05  FILLER                PIC X(57).
      *----------------------------------------------------------------*
      *  処理結果ログファイル（NBAT010L）  133バイト FB                 *
      *----------------------------------------------------------------*
       FD  NBAT010L
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 133 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  NBAT010L-RECORD           PIC X(133).
      *----------------------------------------------------------------*
      *  当日残高ワークファイル（BALKWRK）  160バイト FB                *
      *----------------------------------------------------------------*
       FD  BALKWRK
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 160 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  BALKWRK-RECORD.
           05  BALKWRK-CUST-CODE     PIC X(7).
           05  BALKWRK-STK-CODE      PIC X(6).
           05  BALKWRK-BASE-DATE     PIC 9(8).
           05  BALKWRK-HOLD-QTY      PIC S9(9)  COMP-3.
           05  BALKWRK-UNIT-PRICE    PIC S9(9)V99 COMP-3.
           05  BALKWRK-EXEC-AMT      PIC S9(12) COMP-3.
           05  BALKWRK-EVAL-PRICE    PIC S9(9)V99 COMP-3.
           05  BALKWRK-EVAL-AMT      PIC S9(12) COMP-3.
           05  BALKWRK-EVAL-PL       PIC S9(12) COMP-3.
           05  BALKWRK-EVAL-PL-KBN   PIC X(1).
           05  BALKWRK-PRICE-STATUS  PIC X(1).
           05  BALKWRK-EVAL-DATE     PIC 9(8).
           05  BALKWRK-PREV-HOLD-QTY PIC S9(9)  COMP-3.
           05  BALKWRK-PREV-UNIT-PRC PIC S9(9)V99 COMP-3.
           05  BALKWRK-PREV-EVAL-PRC PIC S9(9)V99 COMP-3.
           05  BALKWRK-ACCT-KBN      PIC X(1).
           05  BALKWRK-MARKET-KBN    PIC X(1).
           05  BALKWRK-CREATE-DATE   PIC 9(8).
           05  BALKWRK-UPD-DATE      PIC 9(8).
           05  BALKWRK-UPD-PGMID     PIC X(7).
           05  FILLER                PIC X(6).
      *----------------------------------------------------------------*
      *  残高更新用ワークファイル（BALKWK2）  100バイト FB              *
      *----------------------------------------------------------------*
       FD  BALKWK2
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 100 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  BALKWK2-RECORD.
           05  BALKWK2-CUST-CODE     PIC X(7).
           05  BALKWK2-STK-CODE      PIC X(6).
           05  BALKWK2-BUY-QTY       PIC S9(9)  COMP-3.
           05  BALKWK2-SELL-QTY      PIC S9(9)  COMP-3.
           05  BALKWK2-BUY-AMT       PIC S9(12) COMP-3.
           05  BALKWK2-SELL-AMT      PIC S9(12) COMP-3.
           05  BALKWK2-BUY-PRICE     PIC S9(9)V99 COMP-3.
           05  FILLER                PIC X(46).
      *
       WORKING-STORAGE SECTION.
      *
      *=============================================================*
      *  定数定義                                                    *
      *=============================================================*
       01  DC-CONSTANTS.
           05  DC-PGM-ID             PIC X(7)   VALUE 'SECB010'.
           05  DC-STATUS-NORMAL      PIC X(2)   VALUE '00'.
           05  DC-STATUS-EOF         PIC X(2)   VALUE '10'.
           05  DC-MAX-ERROR-CNT      PIC S9(4)  COMP VALUE 100.
           05  DC-MAX-STK-CNT        PIC S9(4)  COMP VALUE 5000.
           05  DC-BUYSELL-BUY        PIC X(1)   VALUE '1'.
           05  DC-BUYSELL-SELL       PIC X(1)   VALUE '2'.
           05  DC-TRADE-GENBUTSU     PIC X(1)   VALUE '1'.
      *
      *=============================================================*
      *  FILE STATUS 変数                                            *
      *=============================================================*
       01  WS-FILE-STATUS.
           05  WS-YAKJIN-STATUS      PIC X(2).
           05  WS-CUSTBAL-STATUS     PIC X(2).
           05  WS-CUSTCSH-STATUS     PIC X(2).
           05  WS-STKMST-STATUS      PIC X(2).
           05  WS-CUSTMST-STATUS     PIC X(2).
           05  WS-NBATPRM-STATUS     PIC X(2).
           05  WS-CUSTBALO-STATUS    PIC X(2).
           05  WS-CUSTCSHO-STATUS    PIC X(2).
           05  WS-BALKERR-STATUS     PIC X(2).
           05  WS-CSHWARN-STATUS     PIC X(2).
           05  WS-NBAT010L-STATUS    PIC X(2).
           05  WS-BALKWRK-STATUS     PIC X(2).
           05  WS-BALKWK2-STATUS     PIC X(2).
      *
      *=============================================================*
      *  EOF フラグ                                                  *
      *=============================================================*
       01  WS-EOF-FLAGS.
           05  WS-YAKJIN-EOF         PIC X(1)   VALUE 'N'.
               88  YAKJIN-EOF                   VALUE 'Y'.
               88  YAKJIN-NOT-EOF               VALUE 'N'.
           05  WS-CUSTBAL-EOF        PIC X(1)   VALUE 'N'.
               88  CUSTBAL-EOF                  VALUE 'Y'.
               88  CUSTBAL-NOT-EOF              VALUE 'N'.
           05  WS-CUSTCSH-EOF        PIC X(1)   VALUE 'N'.
               88  CUSTCSH-EOF                  VALUE 'Y'.
               88  CUSTCSH-NOT-EOF              VALUE 'N'.
           05  WS-STKMST-EOF         PIC X(1)   VALUE 'N'.
               88  STKMST-EOF                   VALUE 'Y'.
               88  STKMST-NOT-EOF               VALUE 'N'.
           05  WS-BALKWRK-EOF        PIC X(1)   VALUE 'N'.
               88  BALKWRK-EOF                  VALUE 'Y'.
               88  BALKWRK-NOT-EOF              VALUE 'N'.
           05  WS-BALKWK2-EOF        PIC X(1)   VALUE 'N'.
               88  BALKWK2-EOF                  VALUE 'Y'.
               88  BALKWK2-NOT-EOF              VALUE 'N'.
      *
      *=============================================================*
      *  処理カウンタ・日付                                          *
      *=============================================================*
       01  WS-PROCESS-INFO.
           05  WS-TODAY-DATE         PIC 9(8).
           05  WS-PREV-DATE          PIC 9(8).
           05  WS-BIZDAY-FLG         PIC X(1).
           05  WS-MONTHEND-FLG       PIC X(1).
           05  WS-YEAREND-FLG        PIC X(1).
           05  WS-START-TIME         PIC 9(6).
           05  WS-NORMAL-CNT         PIC S9(9)  COMP-3 VALUE 0.
           05  WS-ERROR-CNT          PIC S9(9)  COMP-3 VALUE 0.
           05  WS-WARN-CNT           PIC S9(9)  COMP-3 VALUE 0.
           05  WS-YAKJIN-CNT         PIC S9(9)  COMP-3 VALUE 0.
           05  WS-DELIV-CNT          PIC S9(9)  COMP-3 VALUE 0.
           05  WS-CUST-CNT           PIC S9(9)  COMP-3 VALUE 0.
           05  WS-RETURN-CODE        PIC S9(4)  COMP   VALUE 0.
      *
      *=============================================================*
      *  計算作業域                                                  *
      *=============================================================*
       01  WS-CALC-WORK.
           05  WS-HOLD-QTY           PIC S9(9)  COMP-3.
           05  WS-BUY-QTY            PIC S9(9)  COMP-3.
           05  WS-SELL-QTY           PIC S9(9)  COMP-3.
           05  WS-BUY-AMT            PIC S9(12) COMP-3.
           05  WS-SELL-AMT           PIC S9(12) COMP-3.
           05  WS-BUY-PRICE          PIC S9(9)V99 COMP-3.
           05  WS-NEW-UNIT-PRICE     PIC S9(9)V99 COMP-3.
           05  WS-NEW-EXEC-AMT       PIC S9(12) COMP-3.
           05  WS-NEW-CASH-BAL       PIC S9(15) COMP-3.
           05  WS-SELL-DELIV-AMT     PIC S9(15) COMP-3.
           05  WS-BUY-DELIV-AMT      PIC S9(15) COMP-3.
           05  WS-YAKJIN-VALID       PIC X(1).
      *
      *=============================================================*
      *  前回処理キー保持域（約定集計用）                            *
      *=============================================================*
       01  WS-PREV-KEY.
           05  WS-PREV-CUST-CODE     PIC X(7)   VALUE SPACES.
           05  WS-PREV-STK-CODE      PIC X(6)   VALUE SPACES.
      *
      *=============================================================*
      *  銘柄マスタテーブル（メモリ展開）                            *
      *=============================================================*
       01  WS-STK-TBL-CNT            PIC S9(4)  COMP VALUE 0.
       01  WS-STK-TBL-IDX            PIC S9(4)  COMP VALUE 0.
       01  WS-STK-FOUND-FLG          PIC X(1)   VALUE 'N'.
           88  STK-FOUND                        VALUE 'Y'.
           88  STK-NOT-FOUND                    VALUE 'N'.
       01  TB-STK-MST-TABLE.
           05  TB-STK-MST            OCCURS 5000 TIMES
                                     INDEXED BY TB-STK-IDX.
               10  TB-STK-CODE       PIC X(6).
               10  TB-STK-NAME       PIC X(20).
               10  TB-STK-MARKET     PIC X(1).
               10  TB-STK-UNIT       PIC S9(7)  COMP-3.
               10  TB-STK-STATUS     PIC X(1).
      *
      *=============================================================*
      *  エラーメッセージ作業域                                      *
      *=============================================================*
       01  WS-ERROR-MSG.
           05  WS-ERR-DTTM           PIC 9(14).
           05  FILLER                PIC X(1)   VALUE SPACE.
           05  WS-ERR-PGMID          PIC X(7).
           05  FILLER                PIC X(1)   VALUE SPACE.
           05  WS-ERR-CODE           PIC X(4).
           05  FILLER                PIC X(1)   VALUE SPACE.
           05  WS-ERR-TEXT           PIC X(60).
      *
      *=============================================================*
      *  処理結果ログ作業域                                          *
      *=============================================================*
       01  WS-LOG-WORK.
           05  WS-LOG-LINE           PIC X(133).
           05  WS-LOG-YAKJIN-CNT     PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-DELIV-CNT      PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-CUST-CNT       PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-NORMAL-CNT     PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-ERROR-CNT      PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-WARN-CNT       PIC ZZZ,ZZZ,ZZ9.
      *
      *=============================================================*
      *  DB2 SQLCA                                                   *
      *=============================================================*
           EXEC SQL
               INCLUDE SQLCA
           END-EXEC.
      *
      *=============================================================*
      *  DB2 ホスト変数                                              *
      *=============================================================*
       01  WS-DB2-HOST-VARS.
           05  WS-CUST-CODE          PIC X(7).
           05  WS-CUST-NAME          PIC X(20).
           05  WS-CUST-ACCT-KBN      PIC X(1).

       *
       *=============================================================*
       *  LINKAGE SECTION（将来拡張用）                              *
       *=============================================================*
       *
       *================================================================*
       *                                                                *
       *  PROCEDURE DIVISION                                            *
       *                                                                *
       *================================================================*
        PROCEDURE DIVISION.
       *
       *================================================================*
       *  0000-MAIN-PROCESS                                             *
       *  メイン処理                                                    *
       *================================================================*
        0000-MAIN-PROCESS SECTION.
            PERFORM 1000-INIT-PROCESS
            IF WS-RETURN-CODE = ZERO
                PERFORM 2000-OPEN-FILES
            END-IF
            IF WS-RETURN-CODE = ZERO
                PERFORM 3000-READ-PARAM
            END-IF
            IF WS-RETURN-CODE = ZERO
                PERFORM 4000-LOAD-STKMST
            END-IF
            IF WS-RETURN-CODE = ZERO
                PERFORM 5000-MAIN-LOOP
            END-IF
            PERFORM 8000-CLOSE-FILES
            PERFORM 9000-END-PROCESS
            STOP RUN.
            EXIT.
       *
       *================================================================*
       *  1000-INIT-PROCESS                                             *
       *  初期処理（作業域初期化・システム日付取得）                    *
       *================================================================*
        1000-INIT-PROCESS SECTION.
            MOVE 'SECB010'          TO WS-ERR-PGMID
            MOVE ZERO               TO WS-RETURN-CODE
            MOVE ZERO               TO WS-NORMAL-CNT
            MOVE ZERO               TO WS-ERROR-CNT
            MOVE ZERO               TO WS-WARN-CNT
            MOVE ZERO               TO WS-YAKJIN-CNT
            MOVE ZERO               TO WS-DELIV-CNT
            MOVE ZERO               TO WS-CUST-CNT
            MOVE SPACES             TO WS-PREV-CUST-CODE
            MOVE SPACES             TO WS-PREV-STK-CODE
            MOVE 'N'                TO WS-YAKJIN-EOF
            MOVE 'N'                TO WS-CUSTBAL-EOF
            MOVE 'N'                TO WS-CUSTCSH-EOF
            MOVE 'N'                TO WS-STKMST-EOF
            MOVE 'N'                TO WS-BALKWRK-EOF
            MOVE 'N'                TO WS-BALKWK2-EOF
            ACCEPT WS-TODAY-DATE    FROM DATE YYYYMMDD
            ACCEPT WS-START-TIME    FROM TIME
            DISPLAY 'SECB010 START ' WS-TODAY-DATE UPON CONSOLE
            EXIT.
       *
       *================================================================*
       *  2000-OPEN-FILES                                               *
       *  ファイルオープン処理                                          *
       *================================================================*
        2000-OPEN-FILES SECTION.
            OPEN INPUT  YAKJIN
            IF WS-YAKJIN-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'YAKJIN OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN INPUT  CUSTBAL
            IF WS-CUSTBAL-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'CUSTBAL OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN INPUT  CUSTCSH
            IF WS-CUSTCSH-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'CUSTCSH OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN INPUT  STKMST
            IF WS-STKMST-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'STKMST OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN INPUT  CUSTMST
            IF WS-CUSTMST-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'CUSTMST OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN INPUT  NBATPRM
            IF WS-NBATPRM-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'NBATPRM OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN OUTPUT CUSTBALO
            IF WS-CUSTBALO-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'CUSTBALO OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN OUTPUT CUSTCSHO
            IF WS-CUSTCSHO-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'CUSTCSHO OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN OUTPUT BALKERR
            IF WS-BALKERR-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'BALKERR OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN OUTPUT CSHWARN
            IF WS-CSHWARN-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'CSHWARN OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN OUTPUT NBAT010L
            IF WS-NBAT010L-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'NBAT010L OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN OUTPUT BALKWRK
            IF WS-BALKWRK-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'BALKWRK OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN OUTPUT BALKWK2
            IF WS-BALKWK2-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'BALKWK2 OPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            EXIT.
       *
       *================================================================*
       *  3000-READ-PARAM                                               *
       *  パラメータファイル読み込み                                    *
       *================================================================*
        3000-READ-PARAM SECTION.
            READ NBATPRM
            IF WS-NBATPRM-STATUS = DC-STATUS-EOF
                MOVE 'E102'         TO WS-ERR-CODE
                MOVE 'NBATPRM EMPTY'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            IF WS-NBATPRM-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E102'         TO WS-ERR-CODE
                MOVE 'NBATPRM READ ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            MOVE NBATPRM-PROC-DATE  TO WS-TODAY-DATE
            MOVE NBATPRM-PREV-DATE  TO WS-PREV-DATE
            MOVE NBATPRM-BIZDAY-FLG TO WS-BIZDAY-FLG
            MOVE NBATPRM-MONTHEND-FLG TO WS-MONTHEND-FLG
            MOVE NBATPRM-YEAREND-FLG  TO WS-YEAREND-FLG
            DISPLAY 'SECB010 PROC-DATE=' WS-TODAY-DATE
                    ' PREV-DATE=' WS-PREV-DATE
                    UPON CONSOLE
            EXIT.
       *
       *================================================================*
       *  4000-LOAD-STKMST                                              *
       *  銘柄マスタ全件メモリ展開                                      *
       *================================================================*
        4000-LOAD-STKMST SECTION.
            MOVE ZERO               TO WS-STK-TBL-CNT
            PERFORM UNTIL STKMST-EOF
                READ STKMST
                    AT END
                        SET STKMST-EOF TO TRUE
                    NOT AT END
                        ADD 1 TO WS-STK-TBL-CNT
                        IF WS-STK-TBL-CNT > DC-MAX-STK-CNT
                            MOVE 'E103'     TO WS-ERR-CODE
                            MOVE 'STKMST TABLE OVERFLOW'
                                            TO WS-ERR-TEXT
                            PERFORM 9200-FILE-ERROR
                            MOVE 8          TO WS-RETURN-CODE
                            SET STKMST-EOF  TO TRUE
                        ELSE
                            MOVE STKMST-STK-CODE
                                TO TB-STK-CODE(WS-STK-TBL-CNT)
                            MOVE STKMST-STK-NAME
                                TO TB-STK-NAME(WS-STK-TBL-CNT)
                            MOVE STKMST-MARKET-KBN
                                TO TB-STK-MARKET(WS-STK-TBL-CNT)
                            MOVE STKMST-UNIT-QTY
                                TO TB-STK-UNIT(WS-STK-TBL-CNT)
                            MOVE STKMST-LIST-KBN
                                TO TB-STK-STATUS(WS-STK-TBL-CNT)
                        END-IF
                END-READ
            END-PERFORM
            EXIT.
       *
       *================================================================*
       *  5000-MAIN-LOOP                                                *
       *  メインループ（約定ファイル読み込み・集計・残高更新）          *
       *================================================================*
        5000-MAIN-LOOP SECTION.
       *    --- フェーズ1: 約定ファイルを読み込みワークファイルへ書き出し ---
            PERFORM 5100-READ-YAKJIN-LOOP
            IF WS-RETURN-CODE NOT = ZERO
                EXIT
            END-IF
       *    --- フェーズ2: ワークファイルをクローズ・再オープン ---
            CLOSE BALKWRK
                  BALKWK2
            OPEN INPUT BALKWRK
            IF WS-BALKWRK-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'BALKWRK REOPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
            OPEN INPUT BALKWK2
            IF WS-BALKWK2-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E101'         TO WS-ERR-CODE
                MOVE 'BALKWK2 REOPEN ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
       *    --- フェーズ3: マッチング処理・残高更新 ---
            PERFORM 6000-MATCH-UPDATE-LOOP
            EXIT.
       *
       *================================================================*
       *  5100-READ-YAKJIN-LOOP                                         *
       *  約定ファイル読み込みループ（当日受渡分抽出・ワーク書き出し）  *
       *================================================================*
        5100-READ-YAKJIN-LOOP SECTION.
            PERFORM UNTIL YAKJIN-EOF
                READ YAKJIN
                    AT END
                        SET YAKJIN-EOF TO TRUE
                    NOT AT END
                        ADD 1 TO WS-YAKJIN-CNT
                        PERFORM 5200-CHECK-YAKJIN
                        IF WS-YAKJIN-VALID = 'Y'
                            PERFORM 5300-WRITE-BALKWRK
                            PERFORM 5400-WRITE-BALKWK2
                        END-IF
                END-READ
            END-PERFORM
            EXIT.
       *
       *================================================================*
       *  5200-CHECK-YAKJIN                                             *
       *  約定レコード妥当性チェック（当日受渡・現物のみ対象）          *
       *================================================================*
        5200-CHECK-YAKJIN SECTION.
            MOVE 'N'                TO WS-YAKJIN-VALID
       *    --- 当日受渡分チェック ---
            IF YAKJIN-DELIV-DATE NOT = WS-TODAY-DATE
                EXIT
            END-IF
       *    --- 現物取引チェック ---
            IF NOT YAKJIN-GENBUTSU
                EXIT
            END-IF
       *    --- 銘柄マスタ存在チェック ---
            MOVE 'N'                TO WS-STK-FOUND-FLG
            PERFORM VARYING WS-STK-TBL-IDX FROM 1 BY 1
                    UNTIL WS-STK-TBL-IDX > WS-STK-TBL-CNT
                        OR STK-FOUND
                IF TB-STK-CODE(WS-STK-TBL-IDX) = YAKJIN-STK-CODE
                    SET STK-FOUND   TO TRUE
                END-IF
            END-PERFORM
            IF STK-NOT-FOUND
                ADD 1               TO WS-ERROR-CNT
                MOVE 'E104'         TO WS-ERR-CODE
                MOVE 'STKMST NOT FOUND'
                                    TO WS-ERR-TEXT
                PERFORM 9500-WRITE-ERROR-LOG
                EXIT
            END-IF
       *    --- エラー件数上限チェック ---
            IF WS-ERROR-CNT > DC-MAX-ERROR-CNT
                MOVE 'E202'         TO WS-ERR-CODE
                MOVE 'ERROR COUNT OVER 100'
                                    TO WS-ERR-TEXT
                PERFORM 9500-WRITE-ERROR-LOG
                MOVE 12             TO WS-RETURN-CODE
                EXIT
            END-IF
            MOVE 'Y'                TO WS-YAKJIN-VALID
            ADD 1                   TO WS-DELIV-CNT
            EXIT.
       *
       *================================================================*
       *  5300-WRITE-BALKWRK                                            *
       *  前日残高ワークファイル書き出し（CUSTBAL→BALKWRK）             *
       *================================================================*
        5300-WRITE-BALKWRK SECTION.
       *    --- 前日残高ファイルから該当レコードを検索 ---
            MOVE SPACES             TO CUSTBAL-RECORD
            MOVE YAKJIN-CUST-CODE   TO CUSTBAL-CUST-CODE
            MOVE YAKJIN-STK-CODE    TO CUSTBAL-STK-CODE
            READ CUSTBAL
            EVALUATE WS-CUSTBAL-STATUS
                WHEN DC-STATUS-NORMAL
                    MOVE CUSTBAL-RECORD TO BALKWRK-RECORD
                    MOVE WS-TODAY-DATE  TO BALKWRK-BASE-DATE
                    MOVE 'SECB010'      TO BALKWRK-UPD-PGMID
                    WRITE BALKWRK-RECORD
                    IF WS-BALKWRK-STATUS NOT = DC-STATUS-NORMAL
                        MOVE 'E105'     TO WS-ERR-CODE
                        MOVE 'BALKWRK WRITE ERROR'
                                        TO WS-ERR-TEXT
                        PERFORM 9200-FILE-ERROR
                        MOVE 8          TO WS-RETURN-CODE
                    END-IF
                WHEN DC-STATUS-EOF
       *            --- 新規銘柄（前日残高なし）は残高ゼロで初期化 ---
                    MOVE SPACES         TO BALKWRK-RECORD
                    MOVE YAKJIN-CUST-CODE TO BALKWRK-CUST-CODE
                    MOVE YAKJIN-STK-CODE  TO BALKWRK-STK-CODE
                    MOVE WS-TODAY-DATE    TO BALKWRK-BASE-DATE
                    MOVE ZERO             TO BALKWRK-HOLD-QTY
                    MOVE ZERO             TO BALKWRK-UNIT-PRICE
                    MOVE ZERO             TO BALKWRK-EXEC-AMT
                    MOVE WS-TODAY-DATE    TO BALKWRK-CREATE-DATE
                    MOVE WS-TODAY-DATE    TO BALKWRK-UPD-DATE
                    MOVE 'SECB010'        TO BALKWRK-UPD-PGMID
                    WRITE BALKWRK-RECORD
                    IF WS-BALKWRK-STATUS NOT = DC-STATUS-NORMAL
                        MOVE 'E105'       TO WS-ERR-CODE
                        MOVE 'BALKWRK WRITE ERROR(NEW)'
                                          TO WS-ERR-TEXT
                        PERFORM 9200-FILE-ERROR
                        MOVE 8            TO WS-RETURN-CODE
                    END-IF
                WHEN OTHER
                    MOVE 'E106'         TO WS-ERR-CODE
                    MOVE 'CUSTBAL READ ERROR'
                                        TO WS-ERR-TEXT
                    PERFORM 9200-FILE-ERROR
                    MOVE 8              TO WS-RETURN-CODE
            END-EVALUATE
            EXIT.
       *
       *================================================================*
       *  5400-WRITE-BALKWK2                                            *
       *  約定集計ワークファイル書き出し（YAKJIN→BALKWK2）              *
       *================================================================*
        5400-WRITE-BALKWK2 SECTION.
            MOVE SPACES             TO BALKWK2-RECORD
            MOVE YAKJIN-CUST-CODE   TO BALKWK2-CUST-CODE
            MOVE YAKJIN-STK-CODE    TO BALKWK2-STK-CODE
            IF YAKJIN-BUY
                MOVE YAKJIN-EXEC-QTY  TO BALKWK2-BUY-QTY
                MOVE ZERO             TO BALKWK2-SELL-QTY
                MOVE YAKJIN-EXEC-AMT  TO BALKWK2-BUY-AMT
                MOVE ZERO             TO BALKWK2-SELL-AMT
                MOVE YAKJIN-EXEC-PRICE TO BALKWK2-BUY-PRICE
            ELSE
                MOVE ZERO             TO BALKWK2-BUY-QTY
                MOVE YAKJIN-EXEC-QTY  TO BALKWK2-SELL-QTY
                MOVE ZERO             TO BALKWK2-BUY-AMT
                MOVE YAKJIN-EXEC-AMT  TO BALKWK2-SELL-AMT
                MOVE ZERO             TO BALKWK2-BUY-PRICE
            END-IF
            WRITE BALKWK2-RECORD
            IF WS-BALKWK2-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E105'         TO WS-ERR-CODE
                MOVE 'BALKWK2 WRITE ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
            END-IF
            EXIT.
       *
       *================================================================*
       *  6000-MATCH-UPDATE-LOOP                                        *
       *  マッチング処理ループ（BALKWRK×BALKWK2→残高更新）             *
       *================================================================*
        6000-MATCH-UPDATE-LOOP SECTION.
       *    --- 初回読み込み ---
            READ BALKWRK
                AT END SET BALKWRK-EOF TO TRUE
            END-READ
            READ BALKWK2
                AT END SET BALKWK2-EOF TO TRUE
            END-READ
       *    --- マッチングループ ---
            PERFORM UNTIL BALKWRK-EOF AND BALKWK2-EOF
                EVALUATE TRUE
                    WHEN BALKWRK-EOF
                        SET BALKWK2-EOF TO TRUE
                    WHEN BALKWK2-EOF
                        SET BALKWRK-EOF TO TRUE
                    WHEN BALKWRK-CUST-CODE < BALKWK2-CUST-CODE
                       OR (BALKWRK-CUST-CODE = BALKWK2-CUST-CODE
                          AND BALKWRK-STK-CODE < BALKWK2-STK-CODE)
       *                --- BALKWRK先行：約定なし→前日残高をそのまま繰越 ---
                        PERFORM 7000-CARRYOVER-BAL
                        READ BALKWRK
                            AT END SET BALKWRK-EOF TO TRUE
                        END-READ
                    WHEN BALKWRK-CUST-CODE = BALKWK2-CUST-CODE
                       AND BALKWRK-STK-CODE = BALKWK2-STK-CODE
       *                --- キー一致：残高更新処理 ---
                        PERFORM 7100-UPDATE-BAL
                        READ BALKWRK
                            AT END SET BALKWRK-EOF TO TRUE
                        END-READ
                        READ BALKWK2
                            AT END SET BALKWK2-EOF TO TRUE
                        END-READ
                    WHEN OTHER
       *                --- BALKWK2先行：前日残高なし（新規）→スキップ ---
                        READ BALKWK2
                            AT END SET BALKWK2-EOF TO TRUE
                        END-READ
                END-EVALUATE
            END-PERFORM
            EXIT.
       *
       *================================================================*
       *  7000-CARRYOVER-BAL                                            *
       *  前日残高繰越処理（約定なし銘柄）                              *
       *================================================================*
        7000-CARRYOVER-BAL SECTION.
            MOVE BALKWRK-RECORD     TO CUSTBALO-RECORD
            MOVE WS-TODAY-DATE      TO CUSTBALO-BASE-DATE
            MOVE WS-TODAY-DATE      TO CUSTBALO-UPD-DATE
            MOVE 'SECB010'          TO CUSTBALO-UPD-PGMID
            WRITE CUSTBALO-RECORD
            IF WS-CUSTBALO-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E105'         TO WS-ERR-CODE
                MOVE 'CUSTBALO WRITE ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
            END-IF
            ADD 1                   TO WS-NORMAL-CNT
            EXIT.
       *
       *================================================================*
       *  7100-UPDATE-BAL                                               *
       *  残高更新処理（総平均法による取得単価再計算）                  *
       *================================================================*
        7100-UPDATE-BAL SECTION.
       *    --- 前日保有数量・金額取得 ---
            MOVE BALKWRK-HOLD-QTY   TO WS-HOLD-QTY
            MOVE BALKWK2-BUY-QTY    TO WS-BUY-QTY
            MOVE BALKWK2-SELL-QTY   TO WS-SELL-QTY
            MOVE BALKWK2-BUY-AMT    TO WS-BUY-AMT
            MOVE BALKWK2-SELL-AMT   TO WS-SELL-AMT
       *    --- 新保有数量計算 ---
            COMPUTE WS-HOLD-QTY = WS-HOLD-QTY
                                + WS-BUY-QTY
                                - WS-SELL-QTY
                ON SIZE ERROR
                    MOVE 'E201'     TO WS-ERR-CODE
                    MOVE 'HOLD-QTY OVERFLOW'
                                    TO WS-ERR-TEXT
                    PERFORM 9500-WRITE-ERROR-LOG
                    ADD 1           TO WS-ERROR-CNT
                    EXIT
            END-COMPUTE
       *    --- 残高マイナスチェック（E201） ---
            IF WS-HOLD-QTY < ZERO
                ADD 1               TO WS-ERROR-CNT
                MOVE 'E201'         TO WS-ERR-CODE
                MOVE 'HOLD-QTY MINUS ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9500-WRITE-ERROR-LOG
       *        --- エラーレコード書き出し ---
                MOVE 'E201'         TO BALKERR-ERR-CODE
                MOVE WS-TODAY-DATE  TO BALKERR-PROC-DATE
                MOVE BALKWRK-CUST-CODE TO BALKERR-CUST-CODE
                MOVE BALKWRK-STK-CODE  TO BALKERR-STK-CODE
                MOVE BALKWRK-HOLD-QTY  TO BALKERR-PREV-HOLD-QTY
                MOVE WS-BUY-QTY        TO BALKERR-BUY-QTY
                MOVE WS-SELL-QTY       TO BALKERR-SELL-QTY
                MOVE WS-HOLD-QTY       TO BALKERR-CALC-HOLD-QTY
                WRITE BALKERR-RECORD
       *        --- エラー件数上限チェック ---
                IF WS-ERROR-CNT > DC-MAX-ERROR-CNT
                    MOVE 'E202'     TO WS-ERR-CODE
                    MOVE 'ERROR COUNT OVER 100'
                                    TO WS-ERR-TEXT
                    PERFORM 9500-WRITE-ERROR-LOG
                    MOVE 12         TO WS-RETURN-CODE
                END-IF
                EXIT
            END-IF
       *    --- 総平均法による取得単価再計算 ---
            IF WS-BUY-QTY > ZERO
                COMPUTE WS-NEW-EXEC-AMT =
                    BALKWRK-EXEC-AMT + WS-BUY-AMT
                    ON SIZE ERROR
                        MOVE 'E201' TO WS-ERR-CODE
                        MOVE 'EXEC-AMT OVERFLOW'
                                    TO WS-ERR-TEXT
                        PERFORM 9500-WRITE-ERROR-LOG
                        ADD 1       TO WS-ERROR-CNT
                        EXIT
                END-COMPUTE
                IF WS-HOLD-QTY > ZERO
                    COMPUTE WS-NEW-UNIT-PRICE =
                        WS-NEW-EXEC-AMT / WS-HOLD-QTY
                        ON SIZE ERROR
                            MOVE 'E201' TO WS-ERR-CODE
                            MOVE 'UNIT-PRICE OVERFLOW'
                                        TO WS-ERR-TEXT
                            PERFORM 9500-WRITE-ERROR-LOG
                            ADD 1       TO WS-ERROR-CNT
                            EXIT
                    END-COMPUTE
                ELSE
                    MOVE ZERO       TO WS-NEW-UNIT-PRICE
                    MOVE ZERO       TO WS-NEW-EXEC-AMT
                END-IF
            ELSE
                MOVE BALKWRK-UNIT-PRICE TO WS-NEW-UNIT-PRICE
                COMPUTE WS-NEW-EXEC-AMT =
                    WS-NEW-UNIT-PRICE * WS-HOLD-QTY
                    ON SIZE ERROR
                        MOVE ZERO   TO WS-NEW-EXEC-AMT
                END-COMPUTE
            END-IF
       *    --- 出力レコード編集 ---
            MOVE BALKWRK-RECORD     TO CUSTBALO-RECORD
            MOVE WS-TODAY-DATE      TO CUSTBALO-BASE-DATE
            MOVE WS-HOLD-QTY        TO CUSTBALO-HOLD-QTY
            MOVE WS-NEW-UNIT-PRICE  TO CUSTBALO-UNIT-PRICE
            MOVE WS-NEW-EXEC-AMT    TO CUSTBALO-EXEC-AMT
            MOVE BALKWRK-HOLD-QTY   TO CUSTBALO-PREV-HOLD-QTY
            MOVE BALKWRK-UNIT-PRICE TO CUSTBALO-PREV-UNIT-PRC
            MOVE WS-TODAY-DATE      TO CUSTBALO-UPD-DATE
            MOVE 'SECB010'          TO CUSTBALO-UPD-PGMID
            WRITE CUSTBALO-RECORD
            IF WS-CUSTBALO-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E105'         TO WS-ERR-CODE
                MOVE 'CUSTBALO WRITE ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
       *    --- 現金残高更新 ---
            PERFORM 7200-UPDATE-CASH
            ADD 1                   TO WS-NORMAL-CNT
            EXIT.
       *
       *================================================================*
       *  7200-UPDATE-CASH                                              *
       *  現金残高更新処理（売買受渡金額の加減算）                      *
       *================================================================*
        7200-UPDATE-CASH SECTION.
       *    --- 現金残高ファイル読み込み ---
            MOVE BALKWRK-CUST-CODE  TO CUSTCSH-CUST-CODE
            READ CUSTCSH
            IF WS-CUSTCSH-STATUS NOT = DC-STATUS-NORMAL
                AND WS-CUSTCSH-STATUS NOT = DC-STATUS-EOF
                MOVE 'E106'         TO WS-ERR-CODE
                MOVE 'CUSTCSH READ ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
                EXIT
            END-IF
       *    --- 受渡金額計算（売：入金、買：出金） ---
            COMPUTE WS-SELL-DELIV-AMT =
                BALKWK2-SELL-AMT
                ON SIZE ERROR
                    MOVE ZERO       TO WS-SELL-DELIV-AMT
            END-COMPUTE
            COMPUTE WS-BUY-DELIV-AMT =
                BALKWK2-BUY-AMT
                ON SIZE ERROR
                    MOVE ZERO       TO WS-BUY-DELIV-AMT
            END-COMPUTE
       *    --- 新現金残高計算 ---
            COMPUTE WS-NEW-CASH-BAL =
                CUSTCSH-CASH-BAL
                + WS-SELL-DELIV-AMT
                - WS-BUY-DELIV-AMT
                ON SIZE ERROR
                    MOVE 'E201'     TO WS-ERR-CODE
                    MOVE 'CASH-BAL OVERFLOW'
                                    TO WS-ERR-TEXT
                    PERFORM 9500-WRITE-ERROR-LOG
                    ADD 1           TO WS-ERROR-CNT
                    EXIT
            END-COMPUTE
       *    --- 現金残高不足チェック（E203：警告） ---
            IF WS-NEW-CASH-BAL < ZERO
                ADD 1               TO WS-WARN-CNT
                MOVE 'W203'         TO CSHWARN-WARN-CODE
                MOVE WS-TODAY-DATE  TO CSHWARN-PROC-DATE
                MOVE BALKWRK-CUST-CODE TO CSHWARN-CUST-CODE
                MOVE CUSTCSH-CASH-BAL  TO CSHWARN-PREV-CASH-BAL
                MOVE WS-NEW-CASH-BAL   TO CSHWARN-NEW-CASH-BAL
                WRITE CSHWARN-RECORD
            END-IF
       *    --- 現金残高ファイル出力 ---
            MOVE CUSTCSH-RECORD     TO CUSTCSHO-RECORD
            MOVE WS-TODAY-DATE      TO CUSTCSHO-BASE-DATE
            MOVE CUSTCSH-CASH-BAL   TO CUSTCSHO-PREV-CASH-BAL
            MOVE WS-NEW-CASH-BAL    TO CUSTCSHO-CASH-BAL
            MOVE WS-TODAY-DATE      TO CUSTCSHO-UPD-DATE
            MOVE 'SECB010'          TO CUSTCSHO-UPD-PGMID
            WRITE CUSTCSHO-RECORD
            IF WS-CUSTCSHO-STATUS NOT = DC-STATUS-NORMAL
                MOVE 'E105'         TO WS-ERR-CODE
                MOVE 'CUSTCSHO WRITE ERROR'
                                    TO WS-ERR-TEXT
                PERFORM 9200-FILE-ERROR
                MOVE 8              TO WS-RETURN-CODE
            END-IF
            EXIT.
       *
       *================================================================*
       *  8000-CLOSE-FILES                                              *
       *  ファイルクローズ処理                                          *
       *================================================================*
        8000-CLOSE-FILES SECTION.
            CLOSE YAKJIN
                  CUSTBAL
                  CUSTCSH
                  STKMST
                  CUSTMST
                  NBATPRM
                  CUSTBALO
                  CUSTCSHO
                  BALKERR
                  CSHWARN
                  NBAT010L
                  BALKWRK
                  BALKWK2.
            EXIT.
       *
       *================================================================*
       *  9000-END-PROCESS                                              *
       *  終了処理（処理結果ログ出力・復帰コード設定）                  *
       *================================================================*
        9000-END-PROCESS SECTION.
       *    --- 処理結果ログ出力 ---
            MOVE SPACES             TO WS-LOG-LINE
            STRING '*** SECB010 処理結果 ***'
                   DELIMITED SIZE   INTO WS-LOG-LINE
            WRITE NBAT010L-RECORD   FROM WS-LOG-LINE
            MOVE SPACES             TO WS-LOG-LINE
            MOVE WS-YAKJIN-CNT      TO WS-LOG-YAKJIN-CNT
            MOVE WS-DELIV-CNT       TO WS-LOG-DELIV-CNT
            MOVE WS-CUST-CNT        TO WS-LOG-CUST-CNT
            MOVE WS-NORMAL-CNT      TO WS-LOG-NORMAL-CNT
            MOVE WS-ERROR-CNT       TO WS-LOG-ERROR-CNT
            MOVE WS-WARN-CNT        TO WS-LOG-WARN-CNT
            STRING '約定件数='      DELIMITED SIZE
                   WS-LOG-YAKJIN-CNT DELIMITED SIZE
                   ' 受渡件数='     DELIMITED SIZE
                   WS-LOG-DELIV-CNT  DELIMITED SIZE
                   ' 顧客件数='     DELIMITED SIZE
                   WS-LOG-CUST-CNT   DELIMITED SIZE
                   INTO WS-LOG-LINE
            WRITE NBAT010L-RECORD   FROM WS-LOG-LINE
            MOVE SPACES             TO WS-LOG-LINE
            STRING '正常件数='      DELIMITED SIZE
                   WS-LOG-NORMAL-CNT DELIMITED SIZE
                   ' エラー件数='   DELIMITED SIZE
                   WS-LOG-ERROR-CNT  DELIMITED SIZE
                   ' 警告件数='     DELIMITED SIZE
                   WS-LOG-WARN-CNT   DELIMITED SIZE
                   INTO WS-LOG-LINE
            WRITE NBAT010L-RECORD   FROM WS-LOG-LINE
       *    --- 復帰コード設定 ---
            MOVE WS-RETURN-CODE     TO RETURN-CODE
            DISPLAY 'SECB010 END RC=' WS-RETURN-CODE UPON CONSOLE
            EXIT.
       *
       *================================================================*
       *  9100-DB-ERROR                                                 *
       *  DB2エラー処理（共通）                                         *
       *================================================================*
        9100-DB-ERROR SECTION.
            MOVE 'SECB010'          TO WS-ERR-PGMID
            PERFORM 9500-WRITE-ERROR-LOG
            DISPLAY 'SECB010 DB2 ERROR SQLCODE=' SQLCODE
                    UPON CONSOLE
            MOVE 8                  TO WS-RETURN-CODE
            EXIT.
       *
       *================================================================*
       *  9200-FILE-ERROR                                               *
       *  ファイルエラー処理（共通）                                    *
       *================================================================*
        9200-FILE-ERROR SECTION.
            MOVE 'SECB010'          TO WS-ERR-PGMID
            PERFORM 9500-WRITE-ERROR-LOG
            DISPLAY 'SECB010 FILE ERROR CODE=' WS-ERR-CODE
                    ' ' WS-ERR-TEXT UPON CONSOLE
            EXIT.
       *
       *================================================================*
       *  9500-WRITE-ERROR-LOG                                          *
       *  エラーログ書き出し処理                                        *
       *================================================================*
        9500-WRITE-ERROR-LOG SECTION.
            ACCEPT WS-ERR-DTTM      FROM DATE YYYYMMDD
            MOVE SPACES             TO WS-LOG-LINE
            STRING WS-ERR-DTTM      DELIMITED SIZE
                   ' '              DELIMITED SIZE
                   WS-ERR-PGMID     DELIMITED SIZE
                   ' '              DELIMITED SIZE
                   WS-ERR-CODE      DELIMITED SIZE
                   ' '              DELIMITED SIZE
                   WS-ERR-TEXT      DELIMITED SIZE
                   INTO WS-LOG-LINE
            WRITE NBAT010L-RECORD   FROM WS-LOG-LINE
            EXIT.
       *
       *================================================================*
       *  9600-WTO-NOTIFY                                               *
       *  WTOオペレータ通知処理                                         *
       *================================================================*
        9600-WTO-NOTIFY SECTION.
            DISPLAY WS-ERR-CODE ' ' WS-ERR-TEXT UPON CONSOLE
            EXIT.
       *
       *================================================================*
       *  9900-ABEND-PROCESS                                            *
       *  異常終了処理（ABEND発行）                                     *
       *================================================================*
        9900-ABEND-PROCESS SECTION.
            DISPLAY 'SECB010 ABEND ' WS-ERR-CODE UPON CONSOLE
            MOVE 16                 TO WS-RETURN-CODE
            MOVE WS-RETURN-CODE     TO RETURN-CODE
            STOP RUN.
            EXIT.
       *================================================================*
       *  END OF PROGRAM SECB010                                        *
       *================================================================*
