      *================================================================*
      *  PROGRAM-ID: SECB020                                          *
      *  PROGRAM-NAME: 損益計算処理                                   *
      *  SYSTEM: 証券基幹システム 夜間バッチサブシステム               *
      *  FUNCTION: NBAT010（残高更新処理）正常終了後に起動。           *
      *            顧客の実現損益・評価損益を計算し、月次・年次        *
      *            累計ファイルを更新する。月末・年度末には確定処理    *
      *            （DB2登録・ゼロクリア）を実行する。                 *
      *  AUTHOR: 田中 一郎  システム開発部 第一開発課                  *
      *  DATE-WRITTEN: 1990-04-01                                      *
      *  REMARKS:                                                       *
      *    入力: YAKJIN（約定）CUSTBAL（残高）STKMST（銘柄MST）        *
      *          JIKAMST（時価）NBATPRM（パラメータ）                  *
      *    入出力: PLCUM（月次累計）PLCUMY（年次累計）                 *
      *            CUSTBALO（残高評価損益反映）                        *
      *    出力: PLREAL（実現損益）PLEVAL（評価損益）                  *
      *          PLERR（エラー）PLWARN（警告）NBAT020L（ログ）         *
      *    ワーク: YAKSWRK（売付ソートWRK）YAKSWK2（売付集計WRK）     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID.    SECB020.
       AUTHOR.        TANAKA ICHIRO.
       DATE-WRITTEN.  1990-04-01.
       DATE-COMPILED.
      *
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-3090.
       OBJECT-COMPUTER. IBM-3090.
      *
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
      *    --- 入力ファイル ---
           SELECT YAKJIN
               ASSIGN TO YAKJIN
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-YAKJIN-STATUS.
           SELECT CUSTBAL
               ASSIGN TO CUSTBAL
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS SEQUENTIAL
               RECORD KEY   IS CUSTBAL-KEY
               FILE STATUS  IS WS-CUSTBAL-STATUS.
           SELECT STKMST
               ASSIGN TO STKMST
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS SEQUENTIAL
               RECORD KEY   IS STKMST-STK-CODE
               FILE STATUS  IS WS-STKMST-STATUS.
           SELECT JIKAMST
               ASSIGN TO JIKAMST
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-JIKAMST-STATUS.
           SELECT NBATPRM
               ASSIGN TO NBATPRM
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-NBATPRM-STATUS.
      *    --- 入出力ファイル ---
           SELECT PLCUM
               ASSIGN TO PLCUM
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS RANDOM
               RECORD KEY   IS PLCUM-KEY
               FILE STATUS  IS WS-PLCUM-STATUS.
           SELECT PLCUMY
               ASSIGN TO PLCUMY
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS RANDOM
               RECORD KEY   IS PLCUMY-KEY
               FILE STATUS  IS WS-PLCUMY-STATUS.
           SELECT CUSTBALO
               ASSIGN TO CUSTBALO
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS RANDOM
               RECORD KEY   IS CUSTBALO-KEY
               FILE STATUS  IS WS-CUSTBALO-STATUS.
      *    --- 出力ファイル ---
           SELECT PLREAL
               ASSIGN TO PLREAL
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-PLREAL-STATUS.
           SELECT PLEVAL
               ASSIGN TO PLEVAL
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-PLEVAL-STATUS.
           SELECT PLERR
               ASSIGN TO PLERR
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-PLERR-STATUS.
           SELECT PLWARN
               ASSIGN TO PLWARN
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-PLWARN-STATUS.
           SELECT NBAT020L
               ASSIGN TO NBAT020L
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-NBAT020L-STATUS.
      *    --- ワークファイル ---
           SELECT YAKSWRK
               ASSIGN TO YAKSWRK
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-YAKSWRK-STATUS.
           SELECT YAKSWK2
               ASSIGN TO YAKSWK2
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-YAKSWK2-STATUS.
      *
       DATA DIVISION.
       FILE SECTION.
      *----------------------------------------------------------------*
      *  YAKJIN: 約定ファイル（200バイト FB）                          *
      *----------------------------------------------------------------*
       FD  YAKJIN
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 200 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  YAKJIN-RECORD.
           05  YAKJIN-CUST-CODE        PIC X(7).
           05  YAKJIN-EXEC-NO          PIC X(10).
           05  YAKJIN-EXEC-DATE        PIC X(8).
           05  YAKJIN-DELIV-DATE       PIC X(8).
           05  YAKJIN-STK-CODE         PIC X(6).
           05  YAKJIN-BAIBAI-KBN       PIC X(1).
               88  YAKJIN-BUY          VALUE '1'.
               88  YAKJIN-SELL         VALUE '2'.
           05  YAKJIN-TORIHIKI-KBN     PIC X(1).
               88  YAKJIN-GENBUTSU     VALUE '1'.
           05  YAKJIN-EXEC-QTY         PIC 9(7)    COMP-3.
           05  YAKJIN-EXEC-PRICE       PIC 9(7)V99 COMP-3.
           05  YAKJIN-EXEC-AMT         PIC 9(12)   COMP-3.
           05  YAKJIN-COMM-AMT         PIC 9(9)    COMP-3.
           05  YAKJIN-TAX-AMT          PIC 9(6)    COMP-3.
           05  YAKJIN-DELIV-AMT        PIC S9(12)  COMP-3.
           05  YAKJIN-STATUS           PIC X(1).
               88  YAKJIN-KAKUTEI      VALUE '1'.
           05  YAKJIN-COMM-CALC-FLG    PIC X(1).
           05  YAKJIN-MARKET-KBN       PIC X(1).
           05  YAKJIN-ACCT-KBN         PIC X(1).
           05  YAKJIN-ORDER-NO         PIC X(10).
           05  YAKJIN-TANTO-CODE       PIC X(5).
           05  YAKJIN-BRANCH-CODE      PIC X(3).
           05  YAKJIN-INPUT-DTTM       PIC X(14).
           05  YAKJIN-UPD-DTTM         PIC X(14).
           05  YAKJIN-CANCEL-REASON    PIC X(2).
           05  YAKJIN-ORG-EXEC-NO      PIC X(10).
           05  FILLER                  PIC X(42).
      *----------------------------------------------------------------*
      *  CUSTBAL: 顧客有価証券残高ファイル（160バイト VSAM KSDS）      *
      *----------------------------------------------------------------*
       FD  CUSTBAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 160 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  CUSTBAL-RECORD.
           05  CUSTBAL-KEY.
               10  CUSTBAL-CUST-CODE   PIC X(7).
               10  CUSTBAL-STK-CODE    PIC X(6).
           05  CUSTBAL-BASE-DATE       PIC X(8).
           05  CUSTBAL-HOLD-QTY        PIC 9(9)    COMP-3.
           05  CUSTBAL-TAKE-PRICE      PIC 9(9)V99 COMP-3.
           05  CUSTBAL-TAKE-AMT        PIC 9(12)   COMP-3.
           05  CUSTBAL-EVAL-PRICE      PIC 9(9)V99 COMP-3.
           05  CUSTBAL-EVAL-AMT        PIC 9(12)   COMP-3.
           05  CUSTBAL-PLEVAL-AMT      PIC S9(12)  COMP-3.
           05  CUSTBAL-PLEVAL-KBN      PIC X(1).
           05  CUSTBAL-JIKA-STATUS     PIC X(1).
           05  CUSTBAL-EVAL-DATE       PIC X(8).
           05  CUSTBAL-PREV-HOLD-QTY   PIC 9(9)    COMP-3.
           05  CUSTBAL-PREV-TAKE-PRC   PIC 9(9)V99 COMP-3.
           05  CUSTBAL-PREV-EVAL-PRC   PIC 9(9)V99 COMP-3.
           05  CUSTBAL-ACCT-KBN        PIC X(1).
           05  CUSTBAL-MARKET-KBN      PIC X(1).
           05  CUSTBAL-CREATE-DATE     PIC X(8).
           05  CUSTBAL-UPD-DATE        PIC X(8).
           05  CUSTBAL-UPD-PGMID       PIC X(7).
           05  FILLER                  PIC X(6).
      *----------------------------------------------------------------*
      *  STKMST: 銘柄マスタファイル（80バイト VSAM KSDS）              *
      *----------------------------------------------------------------*
       FD  STKMST
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  STKMST-RECORD.
           05  STKMST-STK-CODE         PIC X(6).
           05  STKMST-STK-NAME         PIC X(20).
           05  STKMST-MARKET-KBN       PIC X(1).
           05  STKMST-UNIT-QTY         PIC 9(5)    COMP-3.
           05  STKMST-LIST-KBN         PIC X(1).
           05  FILLER                  PIC X(47).
      *----------------------------------------------------------------*
      *  JIKAMST: 時価データファイル（60バイト FB）                    *
      *----------------------------------------------------------------*
       FD  JIKAMST
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 60 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  JIKAMST-RECORD.
           05  JIKAMST-STK-CODE        PIC X(6).
           05  JIKAMST-TODAY-PRICE     PIC 9(7)V99 COMP-3.
           05  JIKAMST-YEST-PRICE      PIC 9(7)V99 COMP-3.
           05  JIKAMST-JIKA-STATUS     PIC X(1).
           05  JIKAMST-PROC-DATE       PIC X(8).
           05  FILLER                  PIC X(36).
      *----------------------------------------------------------------*
      *  NBATPRM: 夜間バッチパラメータファイル（80バイト FB）          *
      *----------------------------------------------------------------*
       FD  NBATPRM
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  NBATPRM-RECORD.
           05  NBATPRM-PROC-DATE       PIC X(8).
           05  NBATPRM-PREV-DATE       PIC X(8).
           05  NBATPRM-BIZDAY-FLG      PIC X(1).
           05  NBATPRM-MONTHEND-FLG    PIC X(1).
           05  NBATPRM-YEAREND-FLG     PIC X(1).
           05  FILLER                  PIC X(61).
      *----------------------------------------------------------------*
      *  PLCUM: 月次実現損益累計ファイル（120バイト VSAM KSDS）        *
      *----------------------------------------------------------------*
       FD  PLCUM
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  PLCUM-RECORD.
           05  PLCUM-KEY.
               10  PLCUM-CUST-CODE     PIC X(7).
               10  PLCUM-STK-CODE      PIC X(6).
           05  PLCUM-BASE-MONTH        PIC X(6).
           05  PLCUM-MONTH-SELL-QTY    PIC 9(9)    COMP-3.
           05  PLCUM-MONTH-SELL-AMT    PIC 9(12)   COMP-3.
           05  PLCUM-MONTH-TAKE-AMT    PIC 9(12)   COMP-3.
           05  PLCUM-MONTH-PL-AMT      PIC S9(12)  COMP-3.
           05  PLCUM-MONTH-GAIN-AMT    PIC 9(12)   COMP-3.
           05  PLCUM-MONTH-LOSS-AMT    PIC 9(12)   COMP-3.
           05  PLCUM-YEAR-SELL-QTY     PIC 9(9)    COMP-3.
           05  PLCUM-YEAR-SELL-AMT     PIC 9(12)   COMP-3.
           05  PLCUM-YEAR-TAKE-AMT     PIC 9(12)   COMP-3.
           05  PLCUM-YEAR-PL-AMT       PIC S9(12)  COMP-3.
           05  PLCUM-YEAR-GAIN-AMT     PIC 9(12)   COMP-3.
           05  PLCUM-YEAR-LOSS-AMT     PIC 9(12)   COMP-3.
           05  PLCUM-UPD-DATE          PIC X(8).
           05  PLCUM-UPD-PGMID         PIC X(7).
           05  FILLER                  PIC X(3).
      *----------------------------------------------------------------*
      *  PLCUMY: 年次実現損益累計ファイル（120バイト VSAM KSDS）       *
      *----------------------------------------------------------------*
       FD  PLCUMY
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  PLCUMY-RECORD.
           05  PLCUMY-KEY.
               10  PLCUMY-CUST-CODE    PIC X(7).
               10  PLCUMY-STK-CODE     PIC X(6).
           05  PLCUMY-BASE-YEAR        PIC X(4).
           05  PLCUMY-YEAR-SELL-QTY    PIC 9(9)    COMP-3.
           05  PLCUMY-YEAR-SELL-AMT    PIC 9(12)   COMP-3.
           05  PLCUMY-YEAR-TAKE-AMT    PIC 9(12)   COMP-3.
           05  PLCUMY-YEAR-PL-AMT      PIC S9(12)  COMP-3.
           05  PLCUMY-YEAR-GAIN-AMT    PIC 9(12)   COMP-3.
           05  PLCUMY-YEAR-LOSS-AMT    PIC 9(12)   COMP-3.
           05  PLCUMY-UPD-DATE         PIC X(8).
           05  PLCUMY-UPD-PGMID        PIC X(7).
           05  FILLER                  PIC X(57).
      *----------------------------------------------------------------*
      *  CUSTBALO: 顧客有価証券残高ファイル（評価損益反映用）          *
      *            （160バイト VSAM KSDS）                             *
      *----------------------------------------------------------------*
       FD  CUSTBALO
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 160 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  CUSTBALO-RECORD.
           05  CUSTBALO-KEY.
               10  CUSTBALO-CUST-CODE  PIC X(7).
               10  CUSTBALO-STK-CODE   PIC X(6).
           05  CUSTBALO-BASE-DATE      PIC X(8).
           05  CUSTBALO-HOLD-QTY       PIC 9(9)    COMP-3.
           05  CUSTBALO-TAKE-PRICE     PIC 9(9)V99 COMP-3.
           05  CUSTBALO-TAKE-AMT       PIC 9(12)   COMP-3.
           05  CUSTBALO-EVAL-PRICE     PIC 9(9)V99 COMP-3.
           05  CUSTBALO-EVAL-AMT       PIC 9(12)   COMP-3.
           05  CUSTBALO-PLEVAL-AMT     PIC S9(12)  COMP-3.
           05  CUSTBALO-PLEVAL-KBN     PIC X(1).
           05  CUSTBALO-JIKA-STATUS    PIC X(1).
           05  CUSTBALO-EVAL-DATE      PIC X(8).
           05  CUSTBALO-PREV-HOLD-QTY  PIC 9(9)    COMP-3.
           05  CUSTBALO-PREV-TAKE-PRC  PIC 9(9)V99 COMP-3.
           05  CUSTBALO-PREV-EVAL-PRC  PIC 9(9)V99 COMP-3.
           05  CUSTBALO-ACCT-KBN       PIC X(1).
           05  CUSTBALO-MARKET-KBN     PIC X(1).
           05  CUSTBALO-CREATE-DATE    PIC X(8).
           05  CUSTBALO-UPD-DATE       PIC X(8).
           05  CUSTBALO-UPD-PGMID      PIC X(7).
           05  FILLER                  PIC X(6).
      *----------------------------------------------------------------*
      *  PLREAL: 実現損益計算結果ファイル（200バイト FB）              *
      *----------------------------------------------------------------*
       FD  PLREAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 200 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  PLREAL-RECORD.
           05  PLREAL-REC-KBN          PIC X(1).
           05  PLREAL-CUST-CODE        PIC X(7).
           05  PLREAL-STK-CODE         PIC X(6).
           05  PLREAL-EXEC-NO          PIC X(10).
           05  PLREAL-EXEC-DATE        PIC X(8).
           05  PLREAL-DELIV-DATE       PIC X(8).
           05  PLREAL-SELL-QTY         PIC 9(7)    COMP-3.
           05  PLREAL-SELL-PRICE       PIC 9(7)V99 COMP-3.
           05  PLREAL-SELL-AMT         PIC 9(12)   COMP-3.
           05  PLREAL-TAKE-PRICE       PIC 9(7)V99 COMP-3.
           05  PLREAL-TAKE-AMT         PIC 9(12)   COMP-3.
           05  PLREAL-PL-AMT           PIC S9(12)  COMP-3.
           05  PLREAL-PL-KBN           PIC X(1).
           05  PLREAL-COMM-AMT         PIC 9(7)    COMP-3.
           05  PLREAL-TAX-AMT          PIC 9(5)    COMP-3.
           05  PLREAL-PRETAX-PL-AMT    PIC S9(12)  COMP-3.
           05  PLREAL-GENSEN-AMT       PIC 9(7)    COMP-3.
           05  PLREAL-AFTERTAX-PL-AMT  PIC S9(12)  COMP-3.
           05  PLREAL-ACCT-KBN         PIC X(1).
           05  PLREAL-PROC-DATE        PIC X(8).
           05  FILLER                  PIC X(46).
      *----------------------------------------------------------------*
      *  PLEVAL: 評価損益計算結果ファイル（200バイト FB）              *
      *----------------------------------------------------------------*
       FD  PLEVAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 200 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  PLEVAL-RECORD.
           05  PLEVAL-REC-KBN          PIC X(1).
           05  PLEVAL-CUST-CODE        PIC X(7).
           05  PLEVAL-STK-CODE         PIC X(6).
           05  PLEVAL-HOLD-QTY         PIC 9(7)    COMP-3.
           05  PLEVAL-TAKE-PRICE       PIC 9(7)V99 COMP-3.
           05  PLEVAL-TAKE-AMT         PIC 9(12)   COMP-3.
           05  PLEVAL-EVAL-PRICE       PIC 9(7)V99 COMP-3.
           05  PLEVAL-EVAL-AMT         PIC 9(12)   COMP-3.
           05  PLEVAL-PL-AMT           PIC S9(12)  COMP-3.
           05  PLEVAL-PL-KBN           PIC X(1).
           05  PLEVAL-JIKA-STATUS      PIC X(1).
           05  PLEVAL-EVAL-DATE        PIC X(8).
           05  PLEVAL-ACCT-KBN         PIC X(1).
           05  PLEVAL-PROC-DATE        PIC X(8).
           05  FILLER                  PIC X(106).
      *----------------------------------------------------------------*
      *  PLERR: 損益計算エラーファイル（120バイト FB）                 *
      *----------------------------------------------------------------*
       FD  PLERR
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  PLERR-RECORD.
           05  PLERR-PROC-DATE         PIC X(8).
           05  PLERR-ERR-CODE          PIC X(4).
           05  PLERR-CUST-CODE         PIC X(7).
           05  PLERR-STK-CODE          PIC X(6).
           05  PLERR-ERR-TEXT          PIC X(50).
           05  FILLER                  PIC X(45).
      *----------------------------------------------------------------*
      *  PLWARN: 損益計算警告ファイル（120バイト FB）                  *
      *----------------------------------------------------------------*
       FD  PLWARN
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  PLWARN-RECORD.
           05  PLWARN-PROC-DATE        PIC X(8).
           05  PLWARN-WARN-CODE        PIC X(4).
           05  PLWARN-CUST-CODE        PIC X(7).
           05  PLWARN-STK-CODE         PIC X(6).
           05  PLWARN-WARN-TEXT        PIC X(50).
           05  FILLER                  PIC X(45).
      *----------------------------------------------------------------*
      *  NBAT020L: 処理結果ログファイル（133バイト FB）                *
      *----------------------------------------------------------------*
       FD  NBAT020L
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 133 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  NBAT020L-RECORD             PIC X(133).
      *----------------------------------------------------------------*
      *  YAKSWRK: 売付約定ソートワークファイル（80バイト FB）          *
      *----------------------------------------------------------------*
       FD  YAKSWRK
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  YAKSWRK-RECORD.
           05  YAKSWRK-CUST-CODE       PIC X(7).
           05  YAKSWRK-STK-CODE        PIC X(6).
           05  YAKSWRK-EXEC-DATE       PIC X(8).
           05  YAKSWRK-EXEC-NO         PIC X(10).
           05  YAKSWRK-SELL-QTY        PIC 9(7)    COMP-3.
           05  YAKSWRK-SELL-PRICE      PIC 9(7)V99 COMP-3.
           05  YAKSWRK-SELL-AMT        PIC 9(12)   COMP-3.
           05  YAKSWRK-DELIV-DATE      PIC X(8).
           05  YAKSWRK-ACCT-KBN        PIC X(1).
           05  FILLER                  PIC X(18).
      *----------------------------------------------------------------*
      *  YAKSWK2: 売付約定集計ワークファイル（80バイト FB）            *
      *----------------------------------------------------------------*
       FD  YAKSWK2
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  YAKSWK2-RECORD.
           05  YAKSWK2-CUST-CODE       PIC X(7).
           05  YAKSWK2-STK-CODE        PIC X(6).
           05  YAKSWK2-AGG-SELL-QTY    PIC 9(9)    COMP-3.
           05  YAKSWK2-AGG-SELL-AMT    PIC 9(12)   COMP-3.
           05  YAKSWK2-AGG-AVG-PRICE   PIC 9(7)V99 COMP-3.
           05  YAKSWK2-EXEC-CNT        PIC 9(5)    COMP-3.
           05  YAKSWK2-DELIV-DATE      PIC X(8).
           05  YAKSWK2-ACCT-KBN        PIC X(1).
           05  FILLER                  PIC X(26).

* Made with Bob

      *
       WORKING-STORAGE SECTION.
      *----------------------------------------------------------------*
      *  定数定義                                                       *
      *----------------------------------------------------------------*
       01  WS-CONSTANTS.
           05  DC-STATUS-NORMAL        PIC XX    VALUE '00'.
           05  DC-STATUS-EOF           PIC XX    VALUE '10'.
           05  DC-STATUS-NOT-FOUND     PIC XX    VALUE '23'.
           05  DC-STATUS-DUP-KEY       PIC XX    VALUE '22'.
           05  DC-MAX-STK-CNT          PIC 9(5)  VALUE 5000.
           05  DC-MAX-JIKA-CNT         PIC 9(5)  VALUE 5000.
           05  DC-MAX-ERROR-CNT        PIC 9(3)  VALUE 100.
           05  DC-PGMID                PIC X(7)  VALUE 'SECB020'.
           05  DC-REC-KBN-REAL         PIC X(1)  VALUE '1'.
           05  DC-REC-KBN-EVAL         PIC X(1)  VALUE '2'.
           05  DC-PL-KBN-ZERO          PIC X(1)  VALUE '0'.
           05  DC-PL-KBN-GAIN          PIC X(1)  VALUE '1'.
           05  DC-PL-KBN-LOSS          PIC X(1)  VALUE '2'.
      *----------------------------------------------------------------*
      *  FILE STATUS 変数                                               *
      *----------------------------------------------------------------*
       01  WS-FILE-STATUS.
           05  WS-YAKJIN-STATUS        PIC XX    VALUE SPACES.
           05  WS-CUSTBAL-STATUS       PIC XX    VALUE SPACES.
           05  WS-STKMST-STATUS        PIC XX    VALUE SPACES.
           05  WS-JIKAMST-STATUS       PIC XX    VALUE SPACES.
           05  WS-NBATPRM-STATUS       PIC XX    VALUE SPACES.
           05  WS-PLCUM-STATUS         PIC XX    VALUE SPACES.
           05  WS-PLCUMY-STATUS        PIC XX    VALUE SPACES.
           05  WS-CUSTBALO-STATUS      PIC XX    VALUE SPACES.
           05  WS-PLREAL-STATUS        PIC XX    VALUE SPACES.
           05  WS-PLEVAL-STATUS        PIC XX    VALUE SPACES.
           05  WS-PLERR-STATUS         PIC XX    VALUE SPACES.
           05  WS-PLWARN-STATUS        PIC XX    VALUE SPACES.
           05  WS-NBAT020L-STATUS      PIC XX    VALUE SPACES.
           05  WS-YAKSWRK-STATUS       PIC XX    VALUE SPACES.
           05  WS-YAKSWK2-STATUS       PIC XX    VALUE SPACES.
      *----------------------------------------------------------------*
      *  EOF フラグ                                                     *
      *----------------------------------------------------------------*
       01  WS-EOF-FLAGS.
           05  WS-YAKJIN-EOF           PIC X(1)  VALUE '0'.
               88  YAKJIN-EOF          VALUE '1'.
               88  YAKJIN-NOT-EOF      VALUE '0'.
           05  WS-CUSTBAL-EOF          PIC X(1)  VALUE '0'.
               88  CUSTBAL-EOF         VALUE '1'.
               88  CUSTBAL-NOT-EOF     VALUE '0'.
           05  WS-STKMST-EOF           PIC X(1)  VALUE '0'.
               88  STKMST-EOF          VALUE '1'.
               88  STKMST-NOT-EOF      VALUE '0'.
           05  WS-JIKAMST-EOF          PIC X(1)  VALUE '0'.
               88  JIKAMST-EOF         VALUE '1'.
               88  JIKAMST-NOT-EOF     VALUE '0'.
           05  WS-YAKSWK2-EOF          PIC X(1)  VALUE '0'.
               88  YAKSWK2-EOF         VALUE '1'.
               88  YAKSWK2-NOT-EOF     VALUE '0'.
           05  WS-PLREAL-EOF           PIC X(1)  VALUE '0'.
               88  PLREAL-EOF          VALUE '1'.
               88  PLREAL-NOT-EOF      VALUE '0'.
           05  WS-PLEVAL-EOF           PIC X(1)  VALUE '0'.
               88  PLEVAL-EOF          VALUE '1'.
               88  PLEVAL-NOT-EOF      VALUE '0'.
      *----------------------------------------------------------------*
      *  処理パラメータ                                                 *
      *----------------------------------------------------------------*
       01  WS-PROC-PARAMS.
           05  WS-PROC-DATE            PIC X(8)  VALUE SPACES.
           05  WS-MONTH-END            PIC X(1)  VALUE '0'.
               88  WS-IS-MONTH-END     VALUE '1'.
           05  WS-YEAR-END             PIC X(1)  VALUE '0'.
               88  WS-IS-YEAR-END      VALUE '1'.
           05  WS-PROC-MONTH           PIC X(6)  VALUE SPACES.
           05  WS-PROC-YEAR            PIC X(4)  VALUE SPACES.
      *----------------------------------------------------------------*
      *  処理カウンタ                                                   *
      *----------------------------------------------------------------*
       01  WS-COUNTERS.
           05  WS-CNT-YAKJ-IN          PIC 9(9)  VALUE ZERO.
           05  WS-CNT-YAKJ-SELL        PIC 9(9)  VALUE ZERO.
           05  WS-CNT-PLREAL-OUT       PIC 9(9)  VALUE ZERO.
           05  WS-CNT-PLEVAL-OUT       PIC 9(9)  VALUE ZERO.
           05  WS-CNT-CUSTBAL-IN       PIC 9(9)  VALUE ZERO.
           05  WS-CNT-CUSTBAL-UPD      PIC 9(9)  VALUE ZERO.
           05  WS-CNT-ERR              PIC 9(9)  VALUE ZERO.
           05  WS-CNT-WARN             PIC 9(9)  VALUE ZERO.
           05  WS-CNT-PLCUM-UPD        PIC 9(9)  VALUE ZERO.
           05  WS-CNT-PLCUMY-UPD       PIC 9(9)  VALUE ZERO.
           05  WS-CNT-MONTH-END        PIC 9(9)  VALUE ZERO.
           05  WS-CNT-YEAR-END         PIC 9(9)  VALUE ZERO.
      *----------------------------------------------------------------*
      *  損益集計金額                                                   *
      *----------------------------------------------------------------*
       01  WS-PL-TOTALS.
           05  WS-AMT-PLREAL-GAIN      PIC S9(15) COMP-3 VALUE ZERO.
           05  WS-AMT-PLREAL-LOSS      PIC S9(15) COMP-3 VALUE ZERO.
           05  WS-AMT-PLEVAL-GAIN      PIC S9(15) COMP-3 VALUE ZERO.
           05  WS-AMT-PLEVAL-LOSS      PIC S9(15) COMP-3 VALUE ZERO.
      *----------------------------------------------------------------*
      *  計算作業域                                                     *
      *----------------------------------------------------------------*
       01  WS-CALC-WORK.
           05  WS-AGG-SELL-QTY         PIC 9(9)    COMP-3 VALUE ZERO.
           05  WS-AGG-SELL-AMT         PIC 9(12)   COMP-3 VALUE ZERO.
           05  WS-AGG-AVG-PRICE        PIC 9(7)V99 COMP-3 VALUE ZERO.
           05  WS-AGG-EXEC-CNT         PIC 9(5)    COMP-3 VALUE ZERO.
           05  WS-PLREAL-AMT           PIC S9(15)  COMP-3 VALUE ZERO.
           05  WS-PLEVAL-AMT           PIC S9(15)  COMP-3 VALUE ZERO.
           05  WS-EVAL-PRICE           PIC 9(7)V99 COMP-3 VALUE ZERO.
           05  WS-EVAL-AMT             PIC 9(12)   COMP-3 VALUE ZERO.
           05  WS-TAKE-AMT             PIC 9(12)   COMP-3 VALUE ZERO.
           05  WS-TODAY-PRICE          PIC 9(7)V99 COMP-3 VALUE ZERO.
           05  WS-YEST-PRICE           PIC 9(7)V99 COMP-3 VALUE ZERO.
           05  WS-JIKA-STATUS          PIC X(1)  VALUE SPACES.
           05  WS-PLREAL-KBN           PIC X(1)  VALUE SPACES.
           05  WS-PLEVAL-KBN           PIC X(1)  VALUE SPACES.
      *----------------------------------------------------------------*
      *  グループブレーク制御                                           *
      *----------------------------------------------------------------*
       01  WS-GROUP-CTRL.
           05  WS-PREV-CUST-CODE       PIC X(7)  VALUE SPACES.
           05  WS-PREV-STK-CODE        PIC X(6)  VALUE SPACES.
           05  WS-CURR-CUST-CODE       PIC X(7)  VALUE SPACES.
           05  WS-CURR-STK-CODE        PIC X(6)  VALUE SPACES.
           05  WS-CURR-ACCT-KBN        PIC X(1)  VALUE SPACES.
           05  WS-CURR-DELIV-DATE      PIC X(8)  VALUE SPACES.
      *----------------------------------------------------------------*
      *  銘柄マスタテーブル（メモリ展開）                               *
      *----------------------------------------------------------------*
       01  WS-STK-MST-TABLE.
           05  WS-STK-TBL-CNT          PIC 9(5)  VALUE ZERO.
           05  WS-STK-TBL-IDX          PIC 9(5)  VALUE ZERO.
           05  WS-STK-TBL              OCCURS 5000 TIMES
                                       INDEXED BY WS-STK-IDX.
               10  TB-STK-CODE         PIC X(6).
               10  TB-STK-NAME         PIC X(20).
               10  TB-STK-MARKET       PIC X(1).
               10  TB-STK-UNIT         PIC 9(5)  COMP-3.
               10  TB-STK-STATUS       PIC X(1).
      *----------------------------------------------------------------*
      *  時価テーブル（メモリ展開）                                     *
      *----------------------------------------------------------------*
       01  WS-JIKA-TABLE.
           05  WS-JIKA-TBL-CNT         PIC 9(5)  VALUE ZERO.
           05  WS-JIKA-TBL-IDX         PIC 9(5)  VALUE ZERO.
           05  WS-JIKA-TBL             OCCURS 5000 TIMES
                                       INDEXED BY WS-JIKA-IDX.
               10  TB-JIKA-STK-CODE    PIC X(6).
               10  TB-JIKA-TODAY-PRC   PIC 9(7)V99 COMP-3.
               10  TB-JIKA-YEST-PRC    PIC 9(7)V99 COMP-3.
               10  TB-JIKA-STATUS      PIC X(1).
      *----------------------------------------------------------------*
      *  テーブル検索結果フラグ                                         *
      *----------------------------------------------------------------*
       01  WS-SEARCH-FLAGS.
           05  WS-STK-FOUND-FLG        PIC X(1)  VALUE 'N'.
               88  STK-FOUND           VALUE 'Y'.
               88  STK-NOT-FOUND       VALUE 'N'.
           05  WS-JIKA-FOUND-FLG       PIC X(1)  VALUE 'N'.
               88  JIKA-FOUND          VALUE 'Y'.
               88  JIKA-NOT-FOUND      VALUE 'N'.
           05  WS-FOUND-STK-NAME       PIC X(20) VALUE SPACES.
           05  WS-FOUND-STK-MARKET     PIC X(1)  VALUE SPACES.
      *----------------------------------------------------------------*
      *  エラー処理作業域                                               *
      *----------------------------------------------------------------*
       01  WS-ERROR-WORK.
           05  WS-ERR-CODE             PIC X(4)  VALUE SPACES.
           05  WS-ERR-TEXT             PIC X(50) VALUE SPACES.
           05  WS-ERR-PGMID            PIC X(7)  VALUE SPACES.
           05  WS-ERR-DTTM             PIC X(8)  VALUE SPACES.
      *----------------------------------------------------------------*
      *  ログ作業域                                                     *
      *----------------------------------------------------------------*
       01  WS-LOG-WORK.
           05  WS-LOG-LINE             PIC X(133) VALUE SPACES.
           05  WS-LOG-START-TIME       PIC X(8)  VALUE SPACES.
           05  WS-LOG-END-TIME         PIC X(8)  VALUE SPACES.
           05  WS-LOG-YAKJ-IN          PIC Z(8)9.
           05  WS-LOG-YAKJ-SELL        PIC Z(8)9.
           05  WS-LOG-PLREAL-OUT       PIC Z(8)9.
           05  WS-LOG-PLEVAL-OUT       PIC Z(8)9.
           05  WS-LOG-CUSTBAL-IN       PIC Z(8)9.
           05  WS-LOG-CUSTBAL-UPD      PIC Z(8)9.
           05  WS-LOG-ERR-CNT          PIC Z(8)9.
           05  WS-LOG-WARN-CNT         PIC Z(8)9.
      *----------------------------------------------------------------*
      *  復帰コード                                                     *
      *----------------------------------------------------------------*
       01  WS-RETURN-CODE              PIC 9(4)  VALUE ZERO.
      *----------------------------------------------------------------*
      *  DB2 SQLCA                                                      *
      *----------------------------------------------------------------*
           EXEC SQL
               INCLUDE SQLCA
           END-EXEC.
      *----------------------------------------------------------------*
      *  DB2 ホスト変数                                                 *
      *----------------------------------------------------------------*
       01  WS-DB2-HOST-VARS.
           05  WS-HV-PROC-DATE         PIC X(8).
           05  WS-HV-PROC-MONTH        PIC X(6).
           05  WS-HV-PROC-YEAR         PIC X(4).
           05  WS-HV-BIZDAY-CNT        PIC S9(9) COMP.
           05  WS-SQLCODE-DISP         PIC S9(9) COMP.
      *
      *================================================================*
      *  PROCEDURE DIVISION                                             *
      *================================================================*
       PROCEDURE DIVISION.
      *================================================================*
      *  0000-MAIN-PROCESS                                              *
      *  メイン処理（全体制御）                                         *
      *================================================================*
       0000-MAIN-PROCESS SECTION.
           PERFORM 1000-INIT-PROCESS
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9200-END-PROCESS
           END-IF
           PERFORM 1100-READ-NBATPRM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9200-END-PROCESS
           END-IF
           PERFORM 2000-OPEN-FILES
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9200-END-PROCESS
           END-IF
           PERFORM 3000-LOAD-MASTERS
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ1: 売付約定抽出（YAKJIN→YAKSWRK） ---
           PERFORM UNTIL YAKJIN-EOF
               PERFORM 4000-EXTRACT-SELL
           END-PERFORM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ2: 売付約定集計（YAKSWRK→YAKSWK2） ---
           PERFORM 4300-AGGREGATE-SELL
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ3: 実現損益計算（マッチング） ---
           PERFORM UNTIL YAKSWK2-EOF AND CUSTBAL-EOF
               PERFORM 5000-CALC-PLREAL
           END-PERFORM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ4: 月次実現損益累計更新 ---
           PERFORM 6000-UPDATE-PLCUM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ5: 年次実現損益累計更新 ---
           PERFORM 6100-UPDATE-PLCUMY
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ6: 評価損益計算（CUSTBAL再オープン） ---
           CLOSE CUSTBAL
           OPEN INPUT CUSTBAL
           IF WS-CUSTBAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E032'             TO WS-ERR-CODE
               MOVE 'CUSTBAL REOPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE '0'                    TO WS-CUSTBAL-EOF
           PERFORM UNTIL CUSTBAL-EOF
               PERFORM 7000-CALC-PLEVAL
           END-PERFORM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ7: 残高ファイルへの評価損益反映 ---
           CLOSE PLEVAL
           OPEN INPUT PLEVAL
           IF WS-PLEVAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E035'             TO WS-ERR-CODE
               MOVE 'PLEVAL REOPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE '0'                    TO WS-PLEVAL-EOF
           PERFORM UNTIL PLEVAL-EOF
               PERFORM 8000-UPDATE-CUSTBALO
           END-PERFORM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ8: 月末・年次確定処理 ---
           IF WS-IS-MONTH-END
               PERFORM 8100-MONTH-END-PROCESS
               IF WS-RETURN-CODE NOT = ZERO
                   PERFORM 9100-CLOSE-FILES
                   PERFORM 9200-END-PROCESS
               END-IF
           END-IF
           IF WS-IS-YEAR-END
               PERFORM 8200-YEAR-END-PROCESS
               IF WS-RETURN-CODE NOT = ZERO
                   PERFORM 9100-CLOSE-FILES
                   PERFORM 9200-END-PROCESS
               END-IF
           END-IF
      *    --- 終了処理 ---
           PERFORM 9000-WRITE-RESULT-LOG
           PERFORM 9100-CLOSE-FILES
           PERFORM 9200-END-PROCESS
           EXIT.
      *
      *================================================================*
      *  1000-INIT-PROCESS                                              *
      *  初期処理（カウンタ初期化・開始時刻取得）                       *
      *================================================================*
       1000-INIT-PROCESS SECTION.
           MOVE ZERO                   TO WS-CNT-YAKJ-IN
           MOVE ZERO                   TO WS-CNT-YAKJ-SELL
           MOVE ZERO                   TO WS-CNT-PLREAL-OUT
           MOVE ZERO                   TO WS-CNT-PLEVAL-OUT
           MOVE ZERO                   TO WS-CNT-CUSTBAL-IN
           MOVE ZERO                   TO WS-CNT-CUSTBAL-UPD
           MOVE ZERO                   TO WS-CNT-ERR
           MOVE ZERO                   TO WS-CNT-WARN
           MOVE ZERO                   TO WS-CNT-PLCUM-UPD
           MOVE ZERO                   TO WS-CNT-PLCUMY-UPD
           MOVE ZERO                   TO WS-CNT-MONTH-END
           MOVE ZERO                   TO WS-CNT-YEAR-END
           MOVE ZERO                   TO WS-AMT-PLREAL-GAIN
           MOVE ZERO                   TO WS-AMT-PLREAL-LOSS
           MOVE ZERO                   TO WS-AMT-PLEVAL-GAIN
           MOVE ZERO                   TO WS-AMT-PLEVAL-LOSS
           MOVE '0'                    TO WS-YAKJIN-EOF
           MOVE '0'                    TO WS-CUSTBAL-EOF
           MOVE '0'                    TO WS-STKMST-EOF
           MOVE '0'                    TO WS-JIKAMST-EOF
           MOVE '0'                    TO WS-YAKSWK2-EOF
           MOVE '0'                    TO WS-PLREAL-EOF
           MOVE '0'                    TO WS-PLEVAL-EOF
           MOVE ZERO                   TO WS-RETURN-CODE
           MOVE SPACES                 TO WS-PROC-DATE
           MOVE SPACES                 TO WS-ERR-CODE
           MOVE SPACES                 TO WS-ERR-TEXT
           MOVE DC-PGMID               TO WS-ERR-PGMID
           ACCEPT WS-LOG-START-TIME    FROM TIME
           DISPLAY 'SECB020S NBAT020 START. DATE='
                   WS-PROC-DATE        UPON CONSOLE
           EXIT.
      *
      *================================================================*
      *  1100-READ-NBATPRM                                              *
      *  パラメータファイル読込・処理日付確認                           *
      *================================================================*
       1100-READ-NBATPRM SECTION.
           OPEN INPUT NBATPRM
           IF WS-NBATPRM-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E001'             TO WS-ERR-CODE
               MOVE 'NBATPRM OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           READ NBATPRM
           IF WS-NBATPRM-STATUS = DC-STATUS-EOF
               MOVE 'E001'             TO WS-ERR-CODE
               MOVE 'NBATPRM EMPTY'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           IF WS-NBATPRM-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E001'             TO WS-ERR-CODE
               MOVE 'NBATPRM READ ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           MOVE NBATPRM-PROC-DATE      TO WS-PROC-DATE
           MOVE NBATPRM-MONTHEND-FLG   TO WS-MONTH-END
           MOVE NBATPRM-YEAREND-FLG    TO WS-YEAR-END
           MOVE WS-PROC-DATE(1:6)      TO WS-PROC-MONTH
           MOVE WS-PROC-DATE(1:4)      TO WS-PROC-YEAR
           CLOSE NBATPRM
      *    --- DB2: 営業日確認 ---
           MOVE WS-PROC-DATE           TO WS-HV-PROC-DATE
           EXEC SQL
               SELECT COUNT(*)
               INTO   :WS-HV-BIZDAY-CNT
               FROM   T_BIZDAY
               WHERE  BIZDAY_DATE = :WS-HV-PROC-DATE
               AND    BIZDAY_FLG  = '1'
           END-EXEC
           IF SQLCODE < 0
               MOVE 'E301'             TO WS-ERR-CODE
               MOVE 'DB2 BIZDAY SELECT ERROR'
                                       TO WS-ERR-TEXT
               MOVE SQLCODE            TO WS-SQLCODE-DISP
               PERFORM 9300-DB-ERROR
               EXIT
           END-IF
           IF WS-HV-BIZDAY-CNT = ZERO
               MOVE 'E002'             TO WS-ERR-CODE
               MOVE 'NOT BIZDAY DATE'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           DISPLAY 'SECB020S NBAT020 START. DATE='
                   WS-PROC-DATE        UPON CONSOLE
           EXIT.
      *
      *================================================================*
      *  2000-OPEN-FILES                                                *
      *  全ファイルオープン                                             *
      *================================================================*
       2000-OPEN-FILES SECTION.
           OPEN INPUT YAKJIN
           IF WS-YAKJIN-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E003'             TO WS-ERR-CODE
               MOVE 'YAKJIN OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN INPUT CUSTBAL
           IF WS-CUSTBAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E004'             TO WS-ERR-CODE
               MOVE 'CUSTBAL OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN INPUT STKMST
           IF WS-STKMST-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E005'             TO WS-ERR-CODE
               MOVE 'STKMST OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN INPUT JIKAMST
           IF WS-JIKAMST-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E006'             TO WS-ERR-CODE
               MOVE 'JIKAMST OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN I-O PLCUM
           IF WS-PLCUM-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E007'             TO WS-ERR-CODE
               MOVE 'PLCUM OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN I-O PLCUMY
           IF WS-PLCUMY-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E008'             TO WS-ERR-CODE
               MOVE 'PLCUMY OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN I-O CUSTBALO
           IF WS-CUSTBALO-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E004'             TO WS-ERR-CODE
               MOVE 'CUSTBALO OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN OUTPUT PLREAL
           IF WS-PLREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E009'             TO WS-ERR-CODE
               MOVE 'PLREAL OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN OUTPUT PLEVAL
           IF WS-PLEVAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E010'             TO WS-ERR-CODE
               MOVE 'PLEVAL OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN OUTPUT PLERR
           IF WS-PLERR-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E011'             TO WS-ERR-CODE
               MOVE 'PLERR OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN OUTPUT PLWARN
           IF WS-PLWARN-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E012'             TO WS-ERR-CODE
               MOVE 'PLWARN OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN OUTPUT NBAT020L
           IF WS-NBAT020L-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E013'             TO WS-ERR-CODE
               MOVE 'NBAT020L OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           OPEN OUTPUT YAKSWRK
           IF WS-YAKSWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E014'             TO WS-ERR-CODE
               MOVE 'YAKSWRK OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           EXIT.
      *
      *================================================================*
      *  3000-LOAD-MASTERS                                              *
      *  マスタデータ読込（銘柄マスタ・時価テーブル展開）               *
      *================================================================*
       3000-LOAD-MASTERS SECTION.
           PERFORM 3100-LOAD-STK-MST
           IF WS-RETURN-CODE NOT = ZERO
               EXIT
           END-IF
           PERFORM 3200-LOAD-JIKA-TBL
           EXIT.
      *
      *================================================================*
      *  3100-LOAD-STK-MST                                              *
      *  銘柄マスタテーブル展開                                         *
      *================================================================*
       3100-LOAD-STK-MST SECTION.
           MOVE ZERO                   TO WS-STK-TBL-CNT
           PERFORM UNTIL STKMST-EOF
               READ STKMST
                   AT END
                       SET STKMST-EOF  TO TRUE
                   NOT AT END
                       ADD 1           TO WS-STK-TBL-CNT
                       IF WS-STK-TBL-CNT > DC-MAX-STK-CNT
                           MOVE 'E016' TO WS-ERR-CODE
                           MOVE 'STKMST TABLE OVERFLOW'
                                       TO WS-ERR-TEXT
                           PERFORM 9400-FILE-ERROR
                           SET STKMST-EOF TO TRUE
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
           IF WS-STK-TBL-CNT = ZERO
               MOVE 'E015'             TO WS-ERR-CODE
               MOVE 'STKMST EMPTY'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           EXIT.
      *
      *================================================================*
      *  3200-LOAD-JIKA-TBL                                             *
      *  時価テーブル展開                                               *
      *================================================================*
       3200-LOAD-JIKA-TBL SECTION.
           MOVE ZERO                   TO WS-JIKA-TBL-CNT
           PERFORM UNTIL JIKAMST-EOF
               READ JIKAMST
                   AT END
                       SET JIKAMST-EOF TO TRUE
                   NOT AT END
                       ADD 1           TO WS-JIKA-TBL-CNT
                       IF WS-JIKA-TBL-CNT > DC-MAX-JIKA-CNT
                           MOVE 'E018' TO WS-ERR-CODE
                           MOVE 'JIKAMST TABLE OVERFLOW'
                                       TO WS-ERR-TEXT
                           PERFORM 9400-FILE-ERROR
                           SET JIKAMST-EOF TO TRUE
                       ELSE
                           MOVE JIKAMST-STK-CODE
                               TO TB-JIKA-STK-CODE(WS-JIKA-TBL-CNT)
                           MOVE JIKAMST-TODAY-PRICE
                               TO TB-JIKA-TODAY-PRC(WS-JIKA-TBL-CNT)
                           MOVE JIKAMST-YEST-PRICE
                               TO TB-JIKA-YEST-PRC(WS-JIKA-TBL-CNT)
                           MOVE JIKAMST-JIKA-STATUS
                               TO TB-JIKA-STATUS(WS-JIKA-TBL-CNT)
                       END-IF
               END-READ
           END-PERFORM
           IF WS-JIKA-TBL-CNT = ZERO
               MOVE 'E017'             TO WS-ERR-CODE
               MOVE 'JIKAMST EMPTY'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           EXIT.

      *
      *================================================================*
      *  4000-EXTRACT-SELL                                              *
      *  売付約定抽出（YAKJIN→YAKSWRK）                                *
      *================================================================*
       4000-EXTRACT-SELL SECTION.
           READ YAKJIN
               AT END
                   SET YAKJIN-EOF      TO TRUE
               NOT AT END
                   ADD 1               TO WS-CNT-YAKJ-IN
                   IF WS-YAKJIN-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E019'     TO WS-ERR-CODE
                       MOVE 'YAKJIN READ ERROR'
                                       TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   ELSE
      *                --- 売付・当日受渡・確定のみ抽出 ---
                       IF YAKJIN-SELL
                          AND YAKJIN-DELIV-DATE = WS-PROC-DATE
                          AND YAKJIN-KAKUTEI
                           MOVE SPACES         TO YAKSWRK-RECORD
                           MOVE YAKJIN-CUST-CODE
                               TO YAKSWRK-CUST-CODE
                           MOVE YAKJIN-STK-CODE
                               TO YAKSWRK-STK-CODE
                           MOVE YAKJIN-EXEC-DATE
                               TO YAKSWRK-EXEC-DATE
                           MOVE YAKJIN-EXEC-NO
                               TO YAKSWRK-EXEC-NO
                           MOVE YAKJIN-EXEC-QTY
                               TO YAKSWRK-SELL-QTY
                           MOVE YAKJIN-EXEC-PRICE
                               TO YAKSWRK-SELL-PRICE
                           MOVE YAKJIN-EXEC-AMT
                               TO YAKSWRK-SELL-AMT
                           MOVE YAKJIN-DELIV-DATE
                               TO YAKSWRK-DELIV-DATE
                           MOVE YAKJIN-ACCT-KBN
                               TO YAKSWRK-ACCT-KBN
                           WRITE YAKSWRK-RECORD
                           IF WS-YAKSWRK-STATUS NOT = DC-STATUS-NORMAL
                               MOVE 'E019'     TO WS-ERR-CODE
                               MOVE 'YAKSWRK WRITE ERROR'
                                               TO WS-ERR-TEXT
                               PERFORM 9400-FILE-ERROR
                           ELSE
                               ADD 1           TO WS-CNT-YAKJ-SELL
                           END-IF
                       END-IF
                   END-IF
           END-READ
           EXIT.
      *
      *================================================================*
      *  4300-AGGREGATE-SELL                                            *
      *  売付約定集計（YAKSWRK→YAKSWK2）                               *
      *================================================================*
       4300-AGGREGATE-SELL SECTION.
      *    --- YAKSWRK クローズ・YAKSWK2 オープン ---
           CLOSE YAKSWRK
           OPEN OUTPUT YAKSWK2
           IF WS-YAKSWK2-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E020'             TO WS-ERR-CODE
               MOVE 'YAKSWK2 OPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
      *    --- YAKSWRK 再オープン（ソート済みとして読込） ---
           OPEN INPUT YAKSWRK
           IF WS-YAKSWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E020'             TO WS-ERR-CODE
               MOVE 'YAKSWRK REOPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
      *    --- グループブレーク集計 ---
           MOVE SPACES                 TO WS-PREV-CUST-CODE
           MOVE SPACES                 TO WS-PREV-STK-CODE
           MOVE ZERO                   TO WS-AGG-SELL-QTY
           MOVE ZERO                   TO WS-AGG-SELL-AMT
           MOVE ZERO                   TO WS-AGG-EXEC-CNT
           MOVE SPACES                 TO WS-CURR-ACCT-KBN
           MOVE SPACES                 TO WS-CURR-DELIV-DATE
           PERFORM UNTIL WS-YAKSWRK-STATUS = DC-STATUS-EOF
               READ YAKSWRK
               IF WS-YAKSWRK-STATUS = DC-STATUS-EOF
                   CONTINUE
               ELSE
                   IF WS-YAKSWRK-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E021'     TO WS-ERR-CODE
                       MOVE 'YAKSWRK READ ERROR'
                                       TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   ELSE
      *                --- グループ変わり判定 ---
                       IF WS-PREV-CUST-CODE NOT = SPACES
                          AND (YAKSWRK-CUST-CODE NOT = WS-PREV-CUST-CODE
                              OR YAKSWRK-STK-CODE NOT = WS-PREV-STK-CODE)
                           PERFORM 4310-WRITE-AGG
                           IF WS-RETURN-CODE NOT = ZERO
                               EXIT
                           END-IF
                           MOVE ZERO   TO WS-AGG-SELL-QTY
                           MOVE ZERO   TO WS-AGG-SELL-AMT
                           MOVE ZERO   TO WS-AGG-EXEC-CNT
                       END-IF
                       MOVE YAKSWRK-CUST-CODE  TO WS-PREV-CUST-CODE
                       MOVE YAKSWRK-STK-CODE   TO WS-PREV-STK-CODE
                       MOVE YAKSWRK-ACCT-KBN   TO WS-CURR-ACCT-KBN
                       MOVE YAKSWRK-DELIV-DATE TO WS-CURR-DELIV-DATE
                       ADD YAKSWRK-SELL-QTY    TO WS-AGG-SELL-QTY
                       ADD YAKSWRK-SELL-AMT    TO WS-AGG-SELL-AMT
                       ADD 1                   TO WS-AGG-EXEC-CNT
                   END-IF
               END-IF
           END-PERFORM
      *    --- 最終グループ書出し ---
           IF WS-PREV-CUST-CODE NOT = SPACES
               PERFORM 4310-WRITE-AGG
           END-IF
      *    --- YAKSWK2 クローズ・再オープン（読込用） ---
           CLOSE YAKSWK2
           OPEN INPUT YAKSWK2
           IF WS-YAKSWK2-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E021'             TO WS-ERR-CODE
               MOVE 'YAKSWK2 REOPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
      *    --- CUSTBAL 先頭レコード読込（マッチング準備） ---
           READ CUSTBAL
               AT END
                   SET CUSTBAL-EOF     TO TRUE
               NOT AT END
                   CONTINUE
           END-READ
      *    --- YAKSWK2 先頭レコード読込（マッチング準備） ---
           READ YAKSWK2
               AT END
                   SET YAKSWK2-EOF     TO TRUE
               NOT AT END
                   CONTINUE
           END-READ
           EXIT.
      *
      *================================================================*
      *  4310-WRITE-AGG                                                 *
      *  集計結果書出し（加重平均単価計算）                             *
      *================================================================*
       4310-WRITE-AGG SECTION.
           COMPUTE WS-AGG-AVG-PRICE =
               WS-AGG-SELL-AMT / WS-AGG-SELL-QTY
               ON SIZE ERROR
                   MOVE 'E900'         TO WS-ERR-CODE
                   MOVE 'AGG-AVG-PRICE CALC ERROR'
                                       TO WS-ERR-TEXT
                   PERFORM 9900-ABEND-PROCESS
           END-COMPUTE
           MOVE SPACES                 TO YAKSWK2-RECORD
           MOVE WS-PREV-CUST-CODE      TO YAKSWK2-CUST-CODE
           MOVE WS-PREV-STK-CODE       TO YAKSWK2-STK-CODE
           MOVE WS-AGG-SELL-QTY        TO YAKSWK2-AGG-SELL-QTY
           MOVE WS-AGG-SELL-AMT        TO YAKSWK2-AGG-SELL-AMT
           MOVE WS-AGG-AVG-PRICE       TO YAKSWK2-AGG-AVG-PRICE
           MOVE WS-AGG-EXEC-CNT        TO YAKSWK2-EXEC-CNT
           MOVE WS-CURR-DELIV-DATE     TO YAKSWK2-DELIV-DATE
           MOVE WS-CURR-ACCT-KBN       TO YAKSWK2-ACCT-KBN
           WRITE YAKSWK2-RECORD
           IF WS-YAKSWK2-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E021'             TO WS-ERR-CODE
               MOVE 'YAKSWK2 WRITE ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           EXIT.
      *
      *================================================================*
      *  5000-CALC-PLREAL                                               *
      *  実現損益計算（マッチングループ制御）                           *
      *================================================================*
       5000-CALC-PLREAL SECTION.
           EVALUATE TRUE
               WHEN YAKSWK2-EOF AND CUSTBAL-EOF
                   CONTINUE
               WHEN YAKSWK2-EOF
      *            --- CUSTBAL のみ存在：売付なし→スキップ ---
                   PERFORM 5400-MATCH-CASE2
               WHEN CUSTBAL-EOF
      *            --- YAKSWK2 のみ存在：残高なし売付→E203 ---
                   PERFORM 5300-MATCH-CASE1
               WHEN YAKSWK2-CUST-CODE < CUSTBAL-CUST-CODE
                  OR (YAKSWK2-CUST-CODE = CUSTBAL-CUST-CODE
                     AND YAKSWK2-STK-CODE < CUSTBAL-STK-CODE)
      *            --- YAKSWK2 先行：残高なし売付→E203 ---
                   PERFORM 5300-MATCH-CASE1
               WHEN YAKSWK2-CUST-CODE > CUSTBAL-CUST-CODE
                  OR (YAKSWK2-CUST-CODE = CUSTBAL-CUST-CODE
                     AND YAKSWK2-STK-CODE > CUSTBAL-STK-CODE)
      *            --- CUSTBAL 先行：売付なし→スキップ ---
                   PERFORM 5400-MATCH-CASE2
               WHEN OTHER
      *            --- キー一致：実現損益計算 ---
                   PERFORM 5500-MATCH-CASE3
           END-EVALUATE
           EXIT.
      *
      *================================================================*
      *  5300-MATCH-CASE1                                               *
      *  マッチングケース1（残高なし売付：E203）                        *
      *================================================================*
       5300-MATCH-CASE1 SECTION.
           ADD 1                       TO WS-CNT-ERR
           MOVE 'E203'                 TO WS-ERR-CODE
           MOVE YAKSWK2-CUST-CODE      TO WS-CURR-CUST-CODE
           MOVE YAKSWK2-STK-CODE       TO WS-CURR-STK-CODE
           MOVE SPACES                 TO PLERR-RECORD
           MOVE WS-PROC-DATE           TO PLERR-PROC-DATE
           MOVE 'E203'                 TO PLERR-ERR-CODE
           MOVE YAKSWK2-CUST-CODE      TO PLERR-CUST-CODE
           MOVE YAKSWK2-STK-CODE       TO PLERR-STK-CODE
           MOVE 'NO CUSTBAL FOR SELL'  TO PLERR-ERR-TEXT
           PERFORM 5700-WRITE-PLERR
           IF WS-CNT-ERR > DC-MAX-ERROR-CNT
               MOVE 'E202'             TO WS-ERR-CODE
               MOVE 'ERROR COUNT OVER 100'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           READ YAKSWK2
               AT END
                   SET YAKSWK2-EOF     TO TRUE
               NOT AT END
                   IF WS-YAKSWK2-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E022'     TO WS-ERR-CODE
                       MOVE 'YAKSWK2 READ ERROR'
                                       TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   END-IF
           END-READ
           EXIT.
      *
      *================================================================*
      *  5400-MATCH-CASE2                                               *
      *  マッチングケース2（当日売付なし：スキップ）                    *
      *================================================================*
       5400-MATCH-CASE2 SECTION.
           READ CUSTBAL
               AT END
                   SET CUSTBAL-EOF     TO TRUE
               NOT AT END
                   IF WS-CUSTBAL-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E023'     TO WS-ERR-CODE
                       MOVE 'CUSTBAL READ ERROR'
                                       TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   END-IF
           END-READ
           EXIT.
      *
      *================================================================*
      *  5500-MATCH-CASE3                                               *
      *  マッチングケース3（両ファイル一致：実現損益計算）              *
      *================================================================*
       5500-MATCH-CASE3 SECTION.
      *    --- 取得単価ゼロチェック（E201） ---
           IF CUSTBAL-TAKE-PRICE = ZERO
               ADD 1                   TO WS-CNT-ERR
               MOVE SPACES             TO PLERR-RECORD
               MOVE WS-PROC-DATE       TO PLERR-PROC-DATE
               MOVE 'E201'             TO PLERR-ERR-CODE
               MOVE CUSTBAL-CUST-CODE  TO PLERR-CUST-CODE
               MOVE CUSTBAL-STK-CODE   TO PLERR-STK-CODE
               MOVE 'TAKE-PRICE IS ZERO'
                                       TO PLERR-ERR-TEXT
               PERFORM 5700-WRITE-PLERR
               IF WS-CNT-ERR > DC-MAX-ERROR-CNT
                   MOVE 'E202'         TO WS-ERR-CODE
                   MOVE 'ERROR COUNT OVER 100'
                                       TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           ELSE
      *        --- 実現損益計算 ---
               COMPUTE WS-PLREAL-AMT =
                   (YAKSWK2-AGG-AVG-PRICE - CUSTBAL-TAKE-PRICE)
                   * YAKSWK2-AGG-SELL-QTY
                   ON SIZE ERROR
                       MOVE 'E901'     TO WS-ERR-CODE
                       MOVE 'PLREAL-AMT CALC OVERFLOW'
                                       TO WS-ERR-TEXT
                       PERFORM 9900-ABEND-PROCESS
               END-COMPUTE
      *        --- 損益区分判定 ---
               EVALUATE TRUE
                   WHEN WS-PLREAL-AMT > ZERO
                       MOVE DC-PL-KBN-GAIN TO WS-PLREAL-KBN
                       ADD WS-PLREAL-AMT TO WS-AMT-PLREAL-GAIN
                   WHEN WS-PLREAL-AMT = ZERO
                       MOVE DC-PL-KBN-ZERO TO WS-PLREAL-KBN
                   WHEN OTHER
                       MOVE DC-PL-KBN-LOSS TO WS-PLREAL-KBN
                       ADD WS-PLREAL-AMT TO WS-AMT-PLREAL-LOSS
               END-EVALUATE
               PERFORM 5600-WRITE-PLREAL
           END-IF
      *    --- 両ファイル次レコード読込 ---
           READ YAKSWK2
               AT END
                   SET YAKSWK2-EOF     TO TRUE
               NOT AT END
                   IF WS-YAKSWK2-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E022'     TO WS-ERR-CODE
                       MOVE 'YAKSWK2 READ ERROR'
                                       TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   END-IF
           END-READ
           READ CUSTBAL
               AT END
                   SET CUSTBAL-EOF     TO TRUE
               NOT AT END
                   IF WS-CUSTBAL-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E023'     TO WS-ERR-CODE
                       MOVE 'CUSTBAL READ ERROR'
                                       TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   END-IF
           END-READ
           EXIT.
      *
      *================================================================*
      *  5600-WRITE-PLREAL                                              *
      *  実現損益計算結果ファイル書出し                                 *
      *================================================================*
       5600-WRITE-PLREAL SECTION.
           MOVE SPACES                 TO PLREAL-RECORD
           MOVE DC-REC-KBN-REAL        TO PLREAL-REC-KBN
           MOVE CUSTBAL-CUST-CODE      TO PLREAL-CUST-CODE
           MOVE CUSTBAL-STK-CODE       TO PLREAL-STK-CODE
           MOVE SPACES                 TO PLREAL-EXEC-NO
           MOVE WS-PROC-DATE           TO PLREAL-EXEC-DATE
           MOVE YAKSWK2-DELIV-DATE     TO PLREAL-DELIV-DATE
           MOVE YAKSWK2-AGG-SELL-QTY   TO PLREAL-SELL-QTY
           MOVE YAKSWK2-AGG-AVG-PRICE  TO PLREAL-SELL-PRICE
           MOVE YAKSWK2-AGG-SELL-AMT   TO PLREAL-SELL-AMT
           MOVE CUSTBAL-TAKE-PRICE     TO PLREAL-TAKE-PRICE
           COMPUTE PLREAL-TAKE-AMT =
               CUSTBAL-TAKE-PRICE * YAKSWK2-AGG-SELL-QTY
               ON SIZE ERROR
                   MOVE ZERO           TO PLREAL-TAKE-AMT
           END-COMPUTE
           MOVE WS-PLREAL-AMT          TO PLREAL-PL-AMT
           MOVE WS-PLREAL-KBN          TO PLREAL-PL-KBN
           MOVE ZERO                   TO PLREAL-COMM-AMT
           MOVE ZERO                   TO PLREAL-TAX-AMT
           MOVE WS-PLREAL-AMT          TO PLREAL-PRETAX-PL-AMT
           MOVE ZERO                   TO PLREAL-GENSEN-AMT
           MOVE WS-PLREAL-AMT          TO PLREAL-AFTERTAX-PL-AMT
           MOVE YAKSWK2-ACCT-KBN       TO PLREAL-ACCT-KBN
           MOVE WS-PROC-DATE           TO PLREAL-PROC-DATE
           WRITE PLREAL-RECORD
           IF WS-PLREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E024'             TO WS-ERR-CODE
               MOVE 'PLREAL WRITE ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           ELSE
               ADD 1                   TO WS-CNT-PLREAL-OUT
           END-IF
           EXIT.
      *
      *================================================================*
      *  5700-WRITE-PLERR                                               *
      *  エラーファイル書出し                                           *
      *================================================================*
       5700-WRITE-PLERR SECTION.
           WRITE PLERR-RECORD
           IF WS-PLERR-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB020E PLERR WRITE ERROR' UPON CONSOLE
           END-IF
           EXIT.
      *
      *================================================================*
      *  6000-UPDATE-PLCUM                                              *
      *  月次実現損益累計ファイル更新                                   *
      *================================================================*
       6000-UPDATE-PLCUM SECTION.
      *    --- PLREAL 再オープン（読込用） ---
           CLOSE PLREAL
           OPEN INPUT PLREAL
           IF WS-PLREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E025'             TO WS-ERR-CODE
               MOVE 'PLREAL REOPEN ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           MOVE '0'                    TO WS-PLREAL-EOF
           PERFORM UNTIL PLREAL-EOF
               READ PLREAL
                   AT END
                       SET PLREAL-EOF  TO TRUE
                   NOT AT END
                       IF WS-PLREAL-STATUS NOT = DC-STATUS-NORMAL
                           MOVE 'E025' TO WS-ERR-CODE
                           MOVE 'PLREAL READ ERROR'
                                       TO WS-ERR-TEXT
                           PERFORM 9400-FILE-ERROR
                       ELSE
                           MOVE PLREAL-CUST-CODE
                               TO PLCUM-CUST-CODE
                           MOVE PLREAL-STK-CODE
                               TO PLCUM-STK-CODE
                           READ PLCUM
                           EVALUATE WS-PLCUM-STATUS
                               WHEN DC-STATUS-NORMAL
                                   PERFORM 6020-REWRITE-PLCUM
                               WHEN DC-STATUS-NOT-FOUND
                                   PERFORM 6010-WRITE-PLCUM-NEW
                               WHEN OTHER
                                   MOVE 'E028'
                                       TO WS-ERR-CODE
                                   MOVE 'PLCUM READ VSAM ERROR'
                                       TO WS-ERR-TEXT
                                   PERFORM 9400-FILE-ERROR
                           END-EVALUATE
                       END-IF
               END-READ
           END-PERFORM
           EXIT.
      *
      *================================================================*
      *  6010-WRITE-PLCUM-NEW                                           *
      *  月次累計新規レコード書出し                                     *
      *================================================================*
       6010-WRITE-PLCUM-NEW SECTION.
           MOVE SPACES                 TO PLCUM-RECORD
           MOVE PLREAL-CUST-CODE       TO PLCUM-CUST-CODE
           MOVE PLREAL-STK-CODE        TO PLCUM-STK-CODE
           MOVE WS-PROC-MONTH          TO PLCUM-BASE-MONTH
           MOVE PLREAL-SELL-QTY        TO PLCUM-MONTH-SELL-QTY
           MOVE PLREAL-SELL-AMT        TO PLCUM-MONTH-SELL-AMT
           MOVE PLREAL-TAKE-AMT        TO PLCUM-MONTH-TAKE-AMT
           MOVE PLREAL-PL-AMT          TO PLCUM-MONTH-PL-AMT
           IF PLREAL-PL-AMT > ZERO
               MOVE PLREAL-PL-AMT      TO PLCUM-MONTH-GAIN-AMT
               MOVE ZERO               TO PLCUM-MONTH-LOSS-AMT
           ELSE
               MOVE ZERO               TO PLCUM-MONTH-GAIN-AMT
               MOVE PLREAL-PL-AMT      TO PLCUM-MONTH-LOSS-AMT
           END-IF
           MOVE PLREAL-SELL-QTY        TO PLCUM-YEAR-SELL-QTY
           MOVE PLREAL-SELL-AMT        TO PLCUM-YEAR-SELL-AMT
           MOVE PLREAL-TAKE-AMT        TO PLCUM-YEAR-TAKE-AMT
           MOVE PLREAL-PL-AMT          TO PLCUM-YEAR-PL-AMT
           IF PLREAL-PL-AMT > ZERO
               MOVE PLREAL-PL-AMT      TO PLCUM-YEAR-GAIN-AMT
               MOVE ZERO               TO PLCUM-YEAR-LOSS-AMT
           ELSE
               MOVE ZERO               TO PLCUM-YEAR-GAIN-AMT
               MOVE PLREAL-PL-AMT      TO PLCUM-YEAR-LOSS-AMT
           END-IF
           MOVE WS-PROC-DATE           TO PLCUM-UPD-DATE
           MOVE DC-PGMID               TO PLCUM-UPD-PGMID
           WRITE PLCUM-RECORD
           IF WS-PLCUM-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E027'             TO WS-ERR-CODE
               MOVE 'PLCUM WRITE ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           ELSE
               ADD 1                   TO WS-CNT-PLCUM-UPD
           END-IF
           EXIT.
      *
      *================================================================*
      *  6020-REWRITE-PLCUM                                             *
      *  月次累計既存レコード更新                                       *
      *================================================================*
       6020-REWRITE-PLCUM SECTION.
           ADD PLREAL-SELL-QTY         TO PLCUM-MONTH-SELL-QTY
           ADD PLREAL-SELL-AMT         TO PLCUM-MONTH-SELL-AMT
           ADD PLREAL-TAKE-AMT         TO PLCUM-MONTH-TAKE-AMT
           ADD PLREAL-PL-AMT           TO PLCUM-MONTH-PL-AMT
           IF PLREAL-PL-AMT > ZERO
               ADD PLREAL-PL-AMT       TO PLCUM-MONTH-GAIN-AMT
           ELSE
               ADD PLREAL-PL-AMT       TO PLCUM-MONTH-LOSS-AMT
           END-IF
           ADD PLREAL-SELL-QTY         TO PLCUM-YEAR-SELL-QTY
           ADD PLREAL-SELL-AMT         TO PLCUM-YEAR-SELL-AMT
           ADD PLREAL-TAKE-AMT         TO PLCUM-YEAR-TAKE-AMT
           ADD PLREAL-PL-AMT           TO PLCUM-YEAR-PL-AMT
           IF PLREAL-PL-AMT > ZERO
               ADD PLREAL-PL-AMT       TO PLCUM-YEAR-GAIN-AMT
           ELSE
               ADD PLREAL-PL-AMT       TO PLCUM-YEAR-LOSS-AMT
           END-IF
           MOVE WS-PROC-DATE           TO PLCUM-UPD-DATE
           MOVE DC-PGMID               TO PLCUM-UPD-PGMID
           REWRITE PLCUM-RECORD
           IF WS-PLCUM-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E026'             TO WS-ERR-CODE
               MOVE 'PLCUM REWRITE ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           ELSE
               ADD 1                   TO WS-CNT-PLCUM-UPD
           END-IF
           EXIT.
      *
      *================================================================*
      *  6100-UPDATE-PLCUMY                                             *
      *  年次実現損益累計ファイル更新                                   *
      *================================================================*
       6100-UPDATE-PLCUMY SECTION.
      *    --- PLREAL 再オープン（読込用） ---
           CLOSE PLREAL
           OPEN INPUT PLREAL
           IF WS-PLREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E025'             TO WS-ERR-CODE
               MOVE 'PLREAL REOPEN(Y) ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
               EXIT
           END-IF
           MOVE '0'                    TO WS-PLREAL-EOF
           PERFORM UNTIL PLREAL-EOF
               READ PLREAL
                   AT END
                       SET PLREAL-EOF  TO TRUE
                   NOT AT END
                       IF WS-PLREAL-STATUS NOT = DC-STATUS-NORMAL
                           MOVE 'E025' TO WS-ERR-CODE
                           MOVE 'PLREAL READ(Y) ERROR'
                                       TO WS-ERR-TEXT
                           PERFORM 9400-FILE-ERROR
                       ELSE
                           MOVE PLREAL-CUST-CODE
                               TO PLCUMY-CUST-CODE
                           MOVE PLREAL-STK-CODE
                               TO PLCUMY-STK-CODE
                           READ PLCUMY
                           EVALUATE WS-PLCUMY-STATUS
                               WHEN DC-STATUS-NORMAL
                                   PERFORM 6120-REWRITE-PLCUMY
                               WHEN DC-STATUS-NOT-FOUND
                                   PERFORM 6110-WRITE-PLCUMY-NEW
                               WHEN OTHER
                                   MOVE 'E031'
                                       TO WS-ERR-CODE
                                   MOVE 'PLCUMY READ VSAM ERROR'
                                       TO WS-ERR-TEXT
                                   PERFORM 9400-FILE-ERROR
                           END-EVALUATE
                       END-IF
               END-READ
           END-PERFORM
           EXIT.
      *
      *================================================================*
      *  6110-WRITE-PLCUMY-NEW                                          *
      *  年次累計新規レコード書出し                                     *
      *================================================================*
       6110-WRITE-PLCUMY-NEW SECTION.
           MOVE SPACES                 TO PLCUMY-RECORD
           MOVE PLREAL-CUST-CODE       TO PLCUMY-CUST-CODE
           MOVE PLREAL-STK-CODE        TO PLCUMY-STK-CODE
           MOVE WS-PROC-YEAR           TO PLCUMY-BASE-YEAR
           MOVE PLREAL-SELL-QTY        TO PLCUMY-YEAR-SELL-QTY
           MOVE PLREAL-SELL-AMT        TO PLCUMY-YEAR-SELL-AMT
           MOVE PLREAL-TAKE-AMT        TO PLCUMY-YEAR-TAKE-AMT
           MOVE PLREAL-PL-AMT          TO PLCUMY-YEAR-PL-AMT
           IF PLREAL-PL-AMT > ZERO
               MOVE PLREAL-PL-AMT      TO PLCUMY-YEAR-GAIN-AMT
               MOVE ZERO               TO PLCUMY-YEAR-LOSS-AMT
           ELSE
               MOVE ZERO               TO PLCUMY-YEAR-GAIN-AMT
               MOVE PLREAL-PL-AMT      TO PLCUMY-YEAR-LOSS-AMT
           END-IF
           MOVE WS-PROC-DATE           TO PLCUMY-UPD-DATE
           MOVE DC-PGMID               TO PLCUMY-UPD-PGMID
           WRITE PLCUMY-RECORD
           IF WS-PLCUMY-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E030'             TO WS-ERR-CODE
               MOVE 'PLCUMY WRITE ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           ELSE
               ADD 1                   TO WS-CNT-PLCUMY-UPD
           END-IF
           EXIT.
      *
      *================================================================*
      *  6120-REWRITE-PLCUMY                                            *
      *  年次累計既存レコード更新                                       *
      *================================================================*
       6120-REWRITE-PLCUMY SECTION.
           ADD PLREAL-SELL-QTY         TO PLCUMY-YEAR-SELL-QTY
           ADD PLREAL-SELL-AMT         TO PLCUMY-YEAR-SELL-AMT
           ADD PLREAL-TAKE-AMT         TO PLCUMY-YEAR-TAKE-AMT
           ADD PLREAL-PL-AMT           TO PLCUMY-YEAR-PL-AMT
           IF PLREAL-PL-AMT > ZERO
               ADD PLREAL-PL-AMT       TO PLCUMY-YEAR-GAIN-AMT
           ELSE
               ADD PLREAL-PL-AMT       TO PLCUMY-YEAR-LOSS-AMT
           END-IF
           MOVE WS-PROC-DATE           TO PLCUMY-UPD-DATE
           MOVE DC-PGMID               TO PLCUMY-UPD-PGMID
           REWRITE PLCUMY-RECORD
           IF WS-PLCUMY-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E029'             TO WS-ERR-CODE
               MOVE 'PLCUMY REWRITE ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           ELSE
               ADD 1                   TO WS-CNT-PLCUMY-UPD
           END-IF
           EXIT.

      *
      *================================================================*
      *  7000-CALC-PLEVAL                                               *
      *  評価損益計算（CUSTBAL全件ループ）                              *
      *================================================================*
       7000-CALC-PLEVAL SECTION.
           READ CUSTBAL
               AT END
                   SET CUSTBAL-EOF     TO TRUE
               NOT AT END
                   IF WS-CUSTBAL-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E033'     TO WS-ERR-CODE
                       MOVE 'CUSTBAL READ ERROR(EVAL)'
                                       TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   ELSE
                       ADD 1           TO WS-CNT-CUSTBAL-IN
      *                --- 保有数量ゼロはスキップ ---
                       IF CUSTBAL-HOLD-QTY = ZERO
                           CONTINUE
                       ELSE
      *                    --- 銘柄マスタ検索 ---
                           PERFORM 7200-SEARCH-STK-TBL
      *                    --- 時価テーブル検索 ---
                           PERFORM 7100-SEARCH-JIKA-TBL
      *                    --- 評価単価決定 ---
                           EVALUATE WS-JIKA-STATUS
                               WHEN '0'
                                   MOVE WS-TODAY-PRICE
                                       TO WS-EVAL-PRICE
                               WHEN '1'
                                   MOVE WS-TODAY-PRICE
                                       TO WS-EVAL-PRICE
                                   ADD 1 TO WS-CNT-WARN
                                   MOVE 'E202'
                                       TO PLWARN-WARN-CODE
                                   MOVE CUSTBAL-CUST-CODE
                                       TO PLWARN-CUST-CODE
                                   MOVE CUSTBAL-STK-CODE
                                       TO PLWARN-STK-CODE
                                   MOVE 'STOP HIGH PRICE'
                                       TO PLWARN-WARN-TEXT
                                   PERFORM 7400-WRITE-PLWARN
                               WHEN '2'
                                   MOVE WS-TODAY-PRICE
                                       TO WS-EVAL-PRICE
                                   ADD 1 TO WS-CNT-WARN
                                   MOVE 'E202'
                                       TO PLWARN-WARN-CODE
                                   MOVE CUSTBAL-CUST-CODE
                                       TO PLWARN-CUST-CODE
                                   MOVE CUSTBAL-STK-CODE
                                       TO PLWARN-STK-CODE
                                   MOVE 'STOP LOW PRICE'
                                       TO PLWARN-WARN-TEXT
                                   PERFORM 7400-WRITE-PLWARN
                               WHEN '3'
                                   MOVE CUSTBAL-PREV-EVAL-PRC
                                       TO WS-EVAL-PRICE
                                   ADD 1 TO WS-CNT-WARN
                                   MOVE 'E202'
                                       TO PLWARN-WARN-CODE
                                   MOVE CUSTBAL-CUST-CODE
                                       TO PLWARN-CUST-CODE
                                   MOVE CUSTBAL-STK-CODE
                                       TO PLWARN-STK-CODE
                                   MOVE 'TRADE SUSPENDED'
                                       TO PLWARN-WARN-TEXT
                                   PERFORM 7400-WRITE-PLWARN
                               WHEN '9'
                                   IF WS-YEST-PRICE > ZERO
                                       MOVE WS-YEST-PRICE
                                           TO WS-EVAL-PRICE
                                   ELSE
                                       MOVE CUSTBAL-TAKE-PRICE
                                           TO WS-EVAL-PRICE
                                   END-IF
                                   ADD 1 TO WS-CNT-WARN
                                   MOVE 'E202'
                                       TO PLWARN-WARN-CODE
                                   MOVE CUSTBAL-CUST-CODE
                                       TO PLWARN-CUST-CODE
                                   MOVE CUSTBAL-STK-CODE
                                       TO PLWARN-STK-CODE
                                   MOVE 'JIKA NOT AVAILABLE'
                                       TO PLWARN-WARN-TEXT
                                   PERFORM 7400-WRITE-PLWARN
                               WHEN OTHER
                                   MOVE CUSTBAL-TAKE-PRICE
                                       TO WS-EVAL-PRICE
                                   ADD 1 TO WS-CNT-WARN
                                   MOVE 'E202'
                                       TO PLWARN-WARN-CODE
                                   MOVE CUSTBAL-CUST-CODE
                                       TO PLWARN-CUST-CODE
                                   MOVE CUSTBAL-STK-CODE
                                       TO PLWARN-STK-CODE
                                   MOVE 'JIKA NOT FOUND'
                                       TO PLWARN-WARN-TEXT
                                   PERFORM 7400-WRITE-PLWARN
                           END-EVALUATE
      *                    --- 評価金額計算 ---
                           COMPUTE WS-EVAL-AMT =
                               WS-EVAL-PRICE * CUSTBAL-HOLD-QTY
                               ON SIZE ERROR
                                   MOVE 'E903'
                                       TO WS-ERR-CODE
                                   MOVE 'EVAL-AMT CALC OVERFLOW'
                                       TO WS-ERR-TEXT
                                   PERFORM 9900-ABEND-PROCESS
                           END-COMPUTE
      *                    --- 取得金額計算 ---
                           COMPUTE WS-TAKE-AMT =
                               CUSTBAL-TAKE-PRICE * CUSTBAL-HOLD-QTY
                               ON SIZE ERROR
                                   MOVE 'E904'
                                       TO WS-ERR-CODE
                                   MOVE 'TAKE-AMT CALC OVERFLOW'
                                       TO WS-ERR-TEXT
                                   PERFORM 9900-ABEND-PROCESS
                           END-COMPUTE
      *                    --- 評価損益計算 ---
                           COMPUTE WS-PLEVAL-AMT =
                               WS-EVAL-AMT - WS-TAKE-AMT
                           END-COMPUTE
      *                    --- 損益区分判定 ---
                           EVALUATE TRUE
                               WHEN WS-PLEVAL-AMT > ZERO
                                   MOVE DC-PL-KBN-GAIN
                                       TO WS-PLEVAL-KBN
                                   ADD WS-PLEVAL-AMT
                                       TO WS-AMT-PLEVAL-GAIN
                               WHEN WS-PLEVAL-AMT = ZERO
                                   MOVE DC-PL-KBN-ZERO
                                       TO WS-PLEVAL-KBN
                               WHEN OTHER
                                   MOVE DC-PL-KBN-LOSS
                                       TO WS-PLEVAL-KBN
                                   ADD WS-PLEVAL-AMT
                                       TO WS-AMT-PLEVAL-LOSS
                           END-EVALUATE
                           PERFORM 7300-WRITE-PLEVAL
                       END-IF
                   END-IF
           END-READ
           EXIT.
      *
      *================================================================*
      *  7100-SEARCH-JIKA-TBL                                           *
      *  時価テーブル検索                                               *
      *================================================================*
       7100-SEARCH-JIKA-TBL SECTION.
           MOVE 'N'                    TO WS-JIKA-FOUND-FLG
           MOVE ZERO                   TO WS-TODAY-PRICE
           MOVE ZERO                   TO WS-YEST-PRICE
           MOVE '9'                    TO WS-JIKA-STATUS
           PERFORM VARYING WS-JIKA-TBL-IDX FROM 1 BY 1
                   UNTIL WS-JIKA-TBL-IDX > WS-JIKA-TBL-CNT
                       OR JIKA-FOUND
               IF TB-JIKA-STK-CODE(WS-JIKA-TBL-IDX)
                   = CUSTBAL-STK-CODE
                   SET JIKA-FOUND      TO TRUE
                   MOVE TB-JIKA-TODAY-PRC(WS-JIKA-TBL-IDX)
                       TO WS-TODAY-PRICE
                   MOVE TB-JIKA-YEST-PRC(WS-JIKA-TBL-IDX)
                       TO WS-YEST-PRICE
                   MOVE TB-JIKA-STATUS(WS-JIKA-TBL-IDX)
                       TO WS-JIKA-STATUS
               END-IF
           END-PERFORM
           EXIT.
      *
      *================================================================*
      *  7200-SEARCH-STK-TBL                                            *
      *  銘柄マスタテーブル検索                                         *
      *================================================================*
       7200-SEARCH-STK-TBL SECTION.
           MOVE 'N'                    TO WS-STK-FOUND-FLG
           MOVE SPACES                 TO WS-FOUND-STK-NAME
           MOVE '9'                    TO WS-FOUND-STK-MARKET
           PERFORM VARYING WS-STK-TBL-IDX FROM 1 BY 1
                   UNTIL WS-STK-TBL-IDX > WS-STK-TBL-CNT
                       OR STK-FOUND
               IF TB-STK-CODE(WS-STK-TBL-IDX) = CUSTBAL-STK-CODE
                   SET STK-FOUND       TO TRUE
                   MOVE TB-STK-NAME(WS-STK-TBL-IDX)
                       TO WS-FOUND-STK-NAME
                   MOVE TB-STK-MARKET(WS-STK-TBL-IDX)
                       TO WS-FOUND-STK-MARKET
               END-IF
           END-PERFORM
           IF STK-NOT-FOUND
               ADD 1                   TO WS-CNT-WARN
               MOVE 'E204'             TO PLWARN-WARN-CODE
               MOVE CUSTBAL-CUST-CODE  TO PLWARN-CUST-CODE
               MOVE CUSTBAL-STK-CODE   TO PLWARN-STK-CODE
               MOVE 'STKMST NOT FOUND'
                                       TO PLWARN-WARN-TEXT
               PERFORM 7400-WRITE-PLWARN
           END-IF
           EXIT.
      *
      *================================================================*
      *  7300-WRITE-PLEVAL                                              *
      *  評価損益計算結果ファイル書出し                                 *
      *================================================================*
       7300-WRITE-PLEVAL SECTION.
           MOVE SPACES                 TO PLEVAL-RECORD
           MOVE DC-REC-KBN-EVAL        TO PLEVAL-REC-KBN
           MOVE CUSTBAL-CUST-CODE      TO PLEVAL-CUST-CODE
           MOVE CUSTBAL-STK-CODE       TO PLEVAL-STK-CODE
           MOVE CUSTBAL-HOLD-QTY       TO PLEVAL-HOLD-QTY
           MOVE CUSTBAL-TAKE-PRICE     TO PLEVAL-TAKE-PRICE
           MOVE WS-TAKE-AMT            TO PLEVAL-TAKE-AMT
           MOVE WS-EVAL-PRICE          TO PLEVAL-EVAL-PRICE
           MOVE WS-EVAL-AMT            TO PLEVAL-EVAL-AMT
           MOVE WS-PLEVAL-AMT          TO PLEVAL-PL-AMT
           MOVE WS-PLEVAL-KBN          TO PLEVAL-PL-KBN
           MOVE WS-JIKA-STATUS         TO PLEVAL-JIKA-STATUS
           MOVE WS-PROC-DATE           TO PLEVAL-EVAL-DATE
           MOVE CUSTBAL-ACCT-KBN       TO PLEVAL-ACCT-KBN
           MOVE WS-PROC-DATE           TO PLEVAL-PROC-DATE
           WRITE PLEVAL-RECORD
           IF WS-PLEVAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E034'             TO WS-ERR-CODE
               MOVE 'PLEVAL WRITE ERROR'
                                       TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           ELSE
               ADD 1                   TO WS-CNT-PLEVAL-OUT
           END-IF
           EXIT.
      *
      *================================================================*
      *  7400-WRITE-PLWARN                                              *
      *  警告ファイル書出し                                             *
      *================================================================*
       7400-WRITE-PLWARN SECTION.
           MOVE WS-PROC-DATE           TO PLWARN-PROC-DATE
           WRITE PLWARN-RECORD
           IF WS-PLWARN-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB020E PLWARN WRITE ERROR' UPON CONSOLE
           END-IF
           EXIT.
      *
      *================================================================*
      *  8000-UPDATE-CUSTBALO                                           *
      *  残高ファイルへの評価損益反映                                   *
      *================================================================*
       8000-UPDATE-CUSTBALO SECTION.
           READ PLEVAL
               AT END
                   SET PLEVAL-EOF      TO TRUE
               NOT AT END
                   IF WS-PLEVAL-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E035'     TO WS-ERR-CODE
                       MOVE 'PLEVAL READ ERROR'
                                       TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   ELSE
                       MOVE PLEVAL-CUST-CODE
                           TO CUSTBALO-CUST-CODE
                       MOVE PLEVAL-STK-CODE
                           TO CUSTBALO-STK-CODE
                       READ CUSTBALO
                       EVALUATE WS-CUSTBALO-STATUS
                           WHEN DC-STATUS-NORMAL
                               MOVE PLEVAL-EVAL-PRICE
                                   TO CUSTBALO-EVAL-PRICE
                               MOVE PLEVAL-EVAL-AMT
                                   TO CUSTBALO-EVAL-AMT
                               MOVE PLEVAL-PL-AMT
                                   TO CUSTBALO-PLEVAL-AMT
                               MOVE PLEVAL-PL-KBN
                                   TO CUSTBALO-PLEVAL-KBN
                               MOVE PLEVAL-JIKA-STATUS
                                   TO CUSTBALO-JIKA-STATUS
                               MOVE WS-PROC-DATE
                                   TO CUSTBALO-EVAL-DATE
                               MOVE WS-PROC-DATE
                                   TO CUSTBALO-UPD-DATE
                               MOVE DC-PGMID
                                   TO CUSTBALO-UPD-PGMID
                               REWRITE CUSTBALO-RECORD
                               IF WS-CUSTBALO-STATUS
                                   NOT = DC-STATUS-NORMAL
                                   MOVE 'E036'
                                       TO WS-ERR-CODE
                                   MOVE 'CUSTBALO REWRITE ERROR'
                                       TO WS-ERR-TEXT
                                   PERFORM 9400-FILE-ERROR
                               ELSE
                                   ADD 1
                                       TO WS-CNT-CUSTBAL-UPD
                               END-IF
                           WHEN DC-STATUS-NOT-FOUND
                               ADD 1   TO WS-CNT-ERR
                               MOVE SPACES
                                   TO PLERR-RECORD
                               MOVE WS-PROC-DATE
                                   TO PLERR-PROC-DATE
                               MOVE 'E205'
                                   TO PLERR-ERR-CODE
                               MOVE PLEVAL-CUST-CODE
                                   TO PLERR-CUST-CODE
                               MOVE PLEVAL-STK-CODE
                                   TO PLERR-STK-CODE
                               MOVE 'CUSTBALO NOT FOUND'
                                   TO PLERR-ERR-TEXT
                               PERFORM 5700-WRITE-PLERR
                           WHEN OTHER
                               MOVE 'E037'
                                   TO WS-ERR-CODE
                               MOVE 'CUSTBALO READ VSAM ERROR'
                                   TO WS-ERR-TEXT
                               PERFORM 9400-FILE-ERROR
                       END-EVALUATE
                   END-IF
           END-READ
           EXIT.
      *
      *================================================================*
      *  8100-MONTH-END-PROCESS                                         *
      *  月次損益確定処理（月末フラグ=1時のみ）                         *
      *================================================================*
       8100-MONTH-END-PROCESS SECTION.
           MOVE WS-PROC-MONTH          TO WS-HV-PROC-MONTH
           EXEC SQL
               INSERT INTO T_PL_MONTH
                   (PROC_MONTH, CUST_CODE, STK_CODE,
                    MONTH_SELL_QTY, MONTH_SELL_AMT, MONTH_TAKE_AMT,
                    MONTH_PL_AMT, MONTH_GAIN_AMT, MONTH_LOSS_AMT,
                    PROC_DATE)
               SELECT
                    :WS-HV-PROC-MONTH,
                    CUST_CODE, STK_CODE,
                    MONTH_SELL_QTY, MONTH_SELL_AMT, MONTH_TAKE_AMT,
                    MONTH_PL_AMT, MONTH_GAIN_AMT, MONTH_LOSS_AMT,
                    :WS-HV-PROC-DATE
               FROM PLCUM_VIEW
           END-EXEC
           IF SQLCODE < 0
               MOVE 'E302'             TO WS-ERR-CODE
               MOVE 'T_PL_MONTH INSERT ERROR'
                                       TO WS-ERR-TEXT
               MOVE SQLCODE            TO WS-SQLCODE-DISP
               PERFORM 9300-DB-ERROR
               EXIT
           END-IF
      *    --- PLCUM 全件読込・月次累計フィールドをゼロクリア ---
           MOVE SPACES                 TO PLCUM-KEY
           START PLCUM KEY >= PLCUM-KEY
           PERFORM UNTIL WS-PLCUM-STATUS = DC-STATUS-EOF
               READ PLCUM NEXT
               IF WS-PLCUM-STATUS = DC-STATUS-EOF
                   CONTINUE
               ELSE
                   IF WS-PLCUM-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E039'     TO WS-ERR-CODE
                       MOVE 'PLCUM READ(CLEAR) ERROR'
                                       TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   ELSE
                       MOVE ZERO       TO PLCUM-MONTH-SELL-QTY
                       MOVE ZERO       TO PLCUM-MONTH-SELL-AMT
                       MOVE ZERO       TO PLCUM-MONTH-TAKE-AMT
                       MOVE ZERO       TO PLCUM-MONTH-PL-AMT
                       MOVE ZERO       TO PLCUM-MONTH-GAIN-AMT
                       MOVE ZERO       TO PLCUM-MONTH-LOSS-AMT
                       MOVE WS-PROC-DATE TO PLCUM-UPD-DATE
                       MOVE DC-PGMID   TO PLCUM-UPD-PGMID
                       REWRITE PLCUM-RECORD
                       IF WS-PLCUM-STATUS NOT = DC-STATUS-NORMAL
                           MOVE 'E039' TO WS-ERR-CODE
                           MOVE 'PLCUM REWRITE(CLEAR) ERROR'
                                       TO WS-ERR-TEXT
                           PERFORM 9400-FILE-ERROR
                       ELSE
                           ADD 1       TO WS-CNT-MONTH-END
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           DISPLAY 'SECB020M NBAT020 MONTH-END PROC COMPLETE. '
                   WS-PROC-MONTH       UPON CONSOLE
           EXIT.
      *
      *================================================================*
      *  8200-YEAR-END-PROCESS                                          *
      *  年次損益確定処理（年度末フラグ=1時のみ）                       *
      *================================================================*
       8200-YEAR-END-PROCESS SECTION.
           MOVE WS-PROC-YEAR           TO WS-HV-PROC-YEAR
           EXEC SQL
               INSERT INTO T_PL_YEAR
                   (PROC_YEAR, CUST_CODE, STK_CODE,
                    YEAR_SELL_QTY, YEAR_SELL_AMT, YEAR_TAKE_AMT,
                    YEAR_PL_AMT, YEAR_GAIN_AMT, YEAR_LOSS_AMT,
                    PROC_DATE)
               SELECT
                    :WS-HV-PROC-YEAR,
                    CUST_CODE, STK_CODE,
                    YEAR_SELL_QTY, YEAR_SELL_AMT, YEAR_TAKE_AMT,
                    YEAR_PL_AMT, YEAR_GAIN_AMT, YEAR_LOSS_AMT,
                    :WS-HV-PROC-DATE
               FROM PLCUMY_VIEW
           END-EXEC
           IF SQLCODE < 0
               MOVE 'E303'             TO WS-ERR-CODE
               MOVE 'T_PL_YEAR INSERT ERROR'
                                       TO WS-ERR-TEXT
               MOVE SQLCODE            TO WS-SQLCODE-DISP
               PERFORM 9300-DB-ERROR
               EXIT
           END-IF
      *    --- PLCUMY 全件読込・年次累計フィールドをゼロクリア ---
           MOVE SPACES                 TO PLCUMY-KEY
           START PLCUMY KEY >= PLCUMY-KEY
           PERFORM UNTIL WS-PLCUMY-STATUS = DC-STATUS-EOF
               READ PLCUMY NEXT
               IF WS-PLCUMY-STATUS = DC-STATUS-EOF
                   CONTINUE
               ELSE
                   IF WS-PLCUMY-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E041'     TO WS-ERR-CODE
                       MOVE 'PLCUMY READ(CLEAR) ERROR'
                                       TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   ELSE
                       MOVE ZERO       TO PLCUMY-YEAR-SELL-QTY
                       MOVE ZERO       TO PLCUMY-YEAR-SELL-AMT
                       MOVE ZERO       TO PLCUMY-YEAR-TAKE-AMT
                       MOVE ZERO       TO PLCUMY-YEAR-PL-AMT
                       MOVE ZERO       TO PLCUMY-YEAR-GAIN-AMT
                       MOVE ZERO       TO PLCUMY-YEAR-LOSS-AMT
                       MOVE WS-PROC-DATE TO PLCUMY-UPD-DATE
                       MOVE DC-PGMID   TO PLCUMY-UPD-PGMID
                       REWRITE PLCUMY-RECORD
                       IF WS-PLCUMY-STATUS NOT = DC-STATUS-NORMAL
                           MOVE 'E041' TO WS-ERR-CODE
                           MOVE 'PLCUMY REWRITE(CLEAR) ERROR'
                                       TO WS-ERR-TEXT
                           PERFORM 9400-FILE-ERROR
                       ELSE
                           ADD 1       TO WS-CNT-YEAR-END
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           DISPLAY 'SECB020Y NBAT020 YEAR-END PROC COMPLETE. '
                   WS-PROC-YEAR        UPON CONSOLE
           EXIT.
      *
      *================================================================*
      *  9000-WRITE-RESULT-LOG                                          *
      *  処理結果ログ出力                                               *
      *================================================================*
       9000-WRITE-RESULT-LOG SECTION.
           ACCEPT WS-LOG-END-TIME      FROM TIME
           MOVE SPACES                 TO WS-LOG-LINE
           STRING '*** SECB020 処理結果 ***'
                  DELIMITED SIZE       INTO WS-LOG-LINE
           WRITE NBAT020L-RECORD       FROM WS-LOG-LINE
           MOVE SPACES                 TO WS-LOG-LINE
           STRING '処理日付='          DELIMITED SIZE
                  WS-PROC-DATE         DELIMITED SIZE
                  ' 開始='             DELIMITED SIZE
                  WS-LOG-START-TIME    DELIMITED SIZE
                  ' 終了='             DELIMITED SIZE
                  WS-LOG-END-TIME      DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT020L-RECORD       FROM WS-LOG-LINE
           MOVE SPACES                 TO WS-LOG-LINE
           MOVE WS-CNT-YAKJ-IN         TO WS-LOG-YAKJ-IN
           MOVE WS-CNT-YAKJ-SELL       TO WS-LOG-YAKJ-SELL
           STRING '約定入力='          DELIMITED SIZE
                  WS-LOG-YAKJ-IN       DELIMITED SIZE
                  ' 売付='             DELIMITED SIZE
                  WS-LOG-YAKJ-SELL     DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT020L-RECORD       FROM WS-LOG-LINE
           MOVE SPACES                 TO WS-LOG-LINE
           MOVE WS-CNT-PLREAL-OUT      TO WS-LOG-PLREAL-OUT
           MOVE WS-CNT-PLEVAL-OUT      TO WS-LOG-PLEVAL-OUT
           MOVE WS-CNT-CUSTBAL-IN      TO WS-LOG-CUSTBAL-IN
           MOVE WS-CNT-CUSTBAL-UPD     TO WS-LOG-CUSTBAL-UPD
           STRING '実現損益='          DELIMITED SIZE
                  WS-LOG-PLREAL-OUT    DELIMITED SIZE
                  ' 評価損益='         DELIMITED SIZE
                  WS-LOG-PLEVAL-OUT    DELIMITED SIZE
                  ' 残高更新='         DELIMITED SIZE
                  WS-LOG-CUSTBAL-UPD   DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT020L-RECORD       FROM WS-LOG-LINE
           MOVE SPACES                 TO WS-LOG-LINE
           MOVE WS-CNT-ERR             TO WS-LOG-ERR-CNT
           MOVE WS-CNT-WARN            TO WS-LOG-WARN-CNT
           STRING 'エラー='            DELIMITED SIZE
                  WS-LOG-ERR-CNT       DELIMITED SIZE
                  ' 警告='             DELIMITED SIZE
                  WS-LOG-WARN-CNT      DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT020L-RECORD       FROM WS-LOG-LINE
           EXIT.
      *
      *================================================================*
      *  9100-CLOSE-FILES                                               *
      *  全ファイルクローズ                                             *
      *================================================================*
       9100-CLOSE-FILES SECTION.
           CLOSE YAKJIN
                 CUSTBAL
                 CUSTBALO
                 STKMST
                 JIKAMST
                 PLCUM
                 PLCUMY
                 PLREAL
                 PLEVAL
                 PLERR
                 PLWARN
                 NBAT020L
                 YAKSWRK
                 YAKSWK2.
           EXIT.
      *
      *================================================================*
      *  9200-END-PROCESS                                               *
      *  終了処理（復帰コード設定・STOP RUN）                           *
      *================================================================*
       9200-END-PROCESS SECTION.
           EVALUATE TRUE
               WHEN WS-CNT-ERR > DC-MAX-ERROR-CNT
                   MOVE 12             TO WS-RETURN-CODE
               WHEN WS-CNT-ERR > ZERO
                   MOVE 8              TO WS-RETURN-CODE
               WHEN WS-CNT-WARN > ZERO
                   MOVE 4              TO WS-RETURN-CODE
               WHEN OTHER
                   MOVE 0              TO WS-RETURN-CODE
           END-EVALUATE
           MOVE WS-RETURN-CODE         TO RETURN-CODE
           EVALUATE WS-RETURN-CODE
               WHEN 0
                   DISPLAY 'SECB020I NBAT020 NORMAL END. DATE='
                           WS-PROC-DATE ' RC=0000'
                           UPON CONSOLE
               WHEN 4
                   DISPLAY 'SECB020W NBAT020 WARNING END. DATE='
                           WS-PROC-DATE ' RC=0004'
                           UPON CONSOLE
               WHEN 8
                   DISPLAY 'SECB020E NBAT020 ERROR END. DATE='
                           WS-PROC-DATE ' RC=0008'
                           UPON CONSOLE
               WHEN OTHER
                   DISPLAY 'SECB020A NBAT020 ABEND. DATE='
                           WS-PROC-DATE ' RC=0012'
                           UPON CONSOLE
           END-EVALUATE
           STOP RUN.
           EXIT.
      *
      *================================================================*
      *  9300-DB-ERROR                                                  *
      *  DB2エラー処理（RC=12）                                         *
      *================================================================*
       9300-DB-ERROR SECTION.
           DISPLAY 'SECB020E DB2 ERROR SQLCODE='
                   WS-SQLCODE-DISP
                   ' ERRCODE=' WS-ERR-CODE
                   UPON CONSOLE
           PERFORM 9100-CLOSE-FILES
           MOVE 12                     TO WS-RETURN-CODE
           MOVE WS-RETURN-CODE         TO RETURN-CODE
           STOP RUN.
           EXIT.
      *
      *================================================================*
      *  9400-FILE-ERROR                                                *
      *  ファイルエラー処理（RC=12）                                    *
      *================================================================*
       9400-FILE-ERROR SECTION.
           DISPLAY 'SECB020E FILE ERROR ERRCODE='
                   WS-ERR-CODE
                   ' ' WS-ERR-TEXT
                   UPON CONSOLE
           PERFORM 9100-CLOSE-FILES
           MOVE 12                     TO WS-RETURN-CODE
           MOVE WS-RETURN-CODE         TO RETURN-CODE
           STOP RUN.
           EXIT.
      *
      *================================================================*
      *  9900-ABEND-PROCESS                                             *
      *  異常終了処理（RC=16）                                          *
      *================================================================*
       9900-ABEND-PROCESS SECTION.
           DISPLAY 'SECB020A ABEND ' WS-ERR-CODE
                   UPON CONSOLE
           PERFORM 9100-CLOSE-FILES
           MOVE 16                     TO WS-RETURN-CODE
           MOVE WS-RETURN-CODE         TO RETURN-CODE
           STOP RUN.
           EXIT.
      *================================================================*
      *  END OF PROGRAM SECB020                                         *
      *================================================================*
