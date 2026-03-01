      *================================================================*
      *  プログラムID  : SECB040                                      *
      *  プログラム名  : 税務計算処理                                 *
      *  システム名    : 証券基幹システム 夜間バッチサブシステム       *
      *  サブシステム  : NBAT040                                      *
      *----------------------------------------------------------------*
      *  機能概要      :                                               *
      *    損益計算処理（NBAT020）および手数料計算処理（NBAT030）の   *
      *    両方が正常終了した後に起動され、租税特別措置法第37条の11   *
      *    に基づく有価証券譲渡益税の源泉徴収税額を計算する。         *
      *    源泉徴収選択口座（口座種別='2'）の顧客を対象に、           *
      *    売付約定金額の0.3%を源泉徴収税額として概算徴収する。       *
      *    実際の譲渡益税額（1.05%）は参考値として計算・出力する。    *
      *----------------------------------------------------------------*
      *  入力ファイル  :                                               *
      *    PLREAL   : 実現損益計算結果ファイル（200バイト FB）        *
      *    COMREAL  : 手数料計算結果ファイル（160バイト FB）          *
      *    CUSTMST  : 顧客マスタファイル（KSDS）                      *
      *    NBATPRM  : バッチ処理パラメータファイル（80バイト FB）     *
      *  入出力ファイル:                                               *
      *    WITHCUMY : 年次源泉徴収累計ファイル（KSDS）                *
      *  出力ファイル  :                                               *
      *    TAXREAL  : 税務計算結果ファイル（120バイト FB）            *
      *    TAXERR   : 税務計算エラーファイル（120バイト FB）          *
      *    NBAT040L : 処理結果ログファイル（133バイト FB）            *
      *  ワークファイル:                                               *
      *    SELLWRK  : 売付約定金額集計ワークファイル（80バイト FB）   *
      *    PLWRK    : 実現損益集計ワークファイル（80バイト FB）       *
      *----------------------------------------------------------------*
      *  DB2テーブル   :                                               *
      *    T_BIZDAY            : 営業日マスタ（SELECT）               *
      *    T_WITHHOLDING_YEAR  : 年次源泉徴収確定テーブル（INSERT）   *
      *----------------------------------------------------------------*
      *  作成日        : 1993/04/01                                    *
      *  作成者        : システム開発部                               *
      *  バージョン    : 1.0                                           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID.    SECB040.
       AUTHOR.        SYSTEM-DEV.
       DATE-WRITTEN.  1993/04/01.
       DATE-COMPILED.
      *
      *================================================================*
      *  ENVIRONMENT DIVISION                                          *
      *================================================================*
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SOURCE-COMPUTER. IBM-3090.
       OBJECT-COMPUTER. IBM-3090.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
      *----------------------------------------------------------------*
      *  PLREAL: 実現損益計算結果ファイル（200バイト FB）             *
      *----------------------------------------------------------------*
           SELECT PLREAL
               ASSIGN TO PLREAL
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-PLREAL-STATUS.
      *----------------------------------------------------------------*
      *  COMREAL: 手数料計算結果ファイル（160バイト FB）              *
      *----------------------------------------------------------------*
           SELECT COMREAL
               ASSIGN TO COMREAL
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-COMREAL-STATUS.
      *----------------------------------------------------------------*
      *  CUSTMST: 顧客マスタファイル（KSDS）                          *
      *----------------------------------------------------------------*
           SELECT CUSTMST
               ASSIGN TO CUSTMST
               ORGANIZATION IS INDEXED
               ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS CUSTMST-CUST-CODE
               FILE STATUS IS WS-CUSTMST-STATUS.
      *----------------------------------------------------------------*
      *  NBATPRM: バッチ処理パラメータファイル（80バイト FB）         *
      *----------------------------------------------------------------*
           SELECT NBATPRM
               ASSIGN TO NBATPRM
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-NBATPRM-STATUS.
      *----------------------------------------------------------------*
      *  WITHCUMY: 年次源泉徴収累計ファイル（KSDS）                   *
      *----------------------------------------------------------------*
           SELECT WITHCUMY
               ASSIGN TO WITHCUMY
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS WITHCUMY-CUST-CODE
               FILE STATUS IS WS-WITHCUMY-STATUS.
      *----------------------------------------------------------------*
      *  TAXREAL: 税務計算結果ファイル（120バイト FB）                *
      *----------------------------------------------------------------*
           SELECT TAXREAL
               ASSIGN TO TAXREAL
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-TAXREAL-STATUS.
      *----------------------------------------------------------------*
      *  TAXERR: 税務計算エラーファイル（120バイト FB）               *
      *----------------------------------------------------------------*
           SELECT TAXERR
               ASSIGN TO TAXERR
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-TAXERR-STATUS.
      *----------------------------------------------------------------*
      *  NBAT040L: 処理結果ログファイル（133バイト FB）               *
      *----------------------------------------------------------------*
           SELECT NBAT040L
               ASSIGN TO NBAT040L
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-NBAT040L-STATUS.
      *----------------------------------------------------------------*
      *  SELLWRK: 売付約定金額集計ワークファイル（80バイト FB）       *
      *----------------------------------------------------------------*
           SELECT SELLWRK
               ASSIGN TO SELLWRK
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-SELLWRK-STATUS.
      *----------------------------------------------------------------*
      *  PLWRK: 実現損益集計ワークファイル（80バイト FB）             *
      *----------------------------------------------------------------*
           SELECT PLWRK
               ASSIGN TO PLWRK
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-PLWRK-STATUS.
      *
      *================================================================*
      *  DATA DIVISION                                                 *
      *================================================================*
       DATA DIVISION.
       FILE SECTION.
      *----------------------------------------------------------------*
      *  PLREAL: 実現損益計算結果ファイル（200バイト FB）             *
      *----------------------------------------------------------------*
       FD  PLREAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 200 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  PLREAL-RECORD.
           05  PLREAL-CUST-CODE             PIC X(7).
           05  PLREAL-STK-CODE              PIC X(6).
           05  PLREAL-EXEC-DATE             PIC X(8).
           05  PLREAL-DELIV-DATE            PIC X(8).
           05  PLREAL-SELL-QTY              PIC 9(9)    COMP-3.
           05  PLREAL-SELL-AMT              PIC 9(12)   COMP-3.
           05  PLREAL-TAKE-AMT              PIC 9(12)   COMP-3.
           05  PLREAL-PL-AMT                PIC S9(15)  COMP-3.
           05  PLREAL-PL-KBN                PIC X(1).
               88  PLREAL-GAIN              VALUE '1'.
               88  PLREAL-LOSS              VALUE '2'.
               88  PLREAL-ZERO              VALUE '0'.
           05  PLREAL-ACCT-KBN              PIC X(1).
           05  FILLER                       PIC X(128).
      *----------------------------------------------------------------*
      *  COMREAL: 手数料計算結果ファイル（160バイト FB）              *
      *----------------------------------------------------------------*
       FD  COMREAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 160 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  COMREAL-RECORD.
           05  COMREAL-CUST-CODE            PIC X(7).
           05  COMREAL-EXEC-NO              PIC X(10).
           05  COMREAL-STK-CODE             PIC X(6).
           05  COMREAL-EXEC-DATE            PIC X(8).
           05  COMREAL-DELIV-DATE           PIC X(8).
           05  COMREAL-BAIBAI-KBN           PIC X(1).
               88  COMREAL-BUY              VALUE '1'.
               88  COMREAL-SELL             VALUE '2'.
           05  COMREAL-TORIHIKI-KBN         PIC X(1).
           05  COMREAL-EXEC-AMT             PIC 9(12)   COMP-3.
           05  COMREAL-COMM-KBN             PIC X(1).
           05  COMREAL-COMM-RATE            PIC 9(3)V99 COMP-3.
           05  COMREAL-COMM-CALC-AMT        PIC 9(7)    COMP-3.
           05  COMREAL-MIN-COMM-FLG         PIC X(1).
           05  COMREAL-COMM-AMT             PIC 9(7)    COMP-3.
           05  COMREAL-TAX-RATE             PIC 9(1)V99 COMP-3.
           05  COMREAL-TAX-AMT              PIC 9(5)    COMP-3.
           05  COMREAL-COMM-TAX-AMT         PIC 9(7)    COMP-3.
           05  COMREAL-DELIV-AMT            PIC S9(12)  COMP-3.
           05  COMREAL-ACCT-KBN             PIC X(1).
           05  COMREAL-PROC-DATE            PIC X(8).
           05  COMREAL-UPD-PGMID            PIC X(7).
           05  FILLER                       PIC X(43).
      *----------------------------------------------------------------*
      *  CUSTMST: 顧客マスタファイル（KSDS）                          *
      *----------------------------------------------------------------*
       FD  CUSTMST
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 100 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  CUSTMST-RECORD.
           05  CUSTMST-CUST-CODE            PIC X(7).
           05  CUSTMST-CUST-NAME            PIC X(20).
           05  CUSTMST-ACCT-TYPE            PIC X(1).
               88  CUSTMST-GENERAL          VALUE '1'.
               88  CUSTMST-WITHHOLDING      VALUE '2'.
           05  FILLER                       PIC X(72).
      *----------------------------------------------------------------*
      *  NBATPRM: バッチ処理パラメータファイル（80バイト FB）         *
      *----------------------------------------------------------------*
       FD  NBATPRM
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  NBATPRM-RECORD.
           05  NBATPRM-PROC-DATE            PIC X(8).
           05  NBATPRM-MONTHEND-FLG         PIC X(1).
           05  NBATPRM-YEAREND-FLG          PIC X(1).
           05  FILLER                       PIC X(70).
      *----------------------------------------------------------------*
      *  WITHCUMY: 年次源泉徴収累計ファイル（KSDS）                   *
      *----------------------------------------------------------------*
       FD  WITHCUMY
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  WITHCUMY-RECORD.
           05  WITHCUMY-CUST-CODE           PIC X(7).
           05  WITHCUMY-YEAR-SELL-AMT       PIC 9(12)   COMP-3.
           05  WITHCUMY-YEAR-WITH-TAX       PIC 9(9)    COMP-3.
           05  WITHCUMY-YEAR-ACTUAL-TAX     PIC 9(9)    COMP-3.
           05  WITHCUMY-FIRST-DATE          PIC X(8).
           05  WITHCUMY-LAST-UPD-DATE       PIC X(8).
           05  FILLER                       PIC X(32).
      *----------------------------------------------------------------*
      *  TAXREAL: 税務計算結果ファイル（120バイト FB）                *
      *----------------------------------------------------------------*
       FD  TAXREAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  TAXREAL-RECORD.
           05  TAXREAL-PROC-DATE            PIC X(8).
           05  TAXREAL-CUST-CODE            PIC X(7).
           05  TAXREAL-SELL-CNT             PIC 9(5)    COMP-3.
           05  TAXREAL-SELL-AMT             PIC 9(12)   COMP-3.
           05  TAXREAL-PL-AMT               PIC S9(15)  COMP-3.
           05  TAXREAL-WITHHOLDING-TAX      PIC 9(9)    COMP-3.
           05  TAXREAL-ACTUAL-TAX           PIC 9(9)    COMP-3.
           05  TAXREAL-OVER-UNDER-TAX       PIC S9(9)   COMP-3.
           05  TAXREAL-ACCT-TYPE            PIC X(1).
           05  FILLER                       PIC X(71).
      *----------------------------------------------------------------*
      *  TAXERR: 税務計算エラーファイル（120バイト FB）               *
      *----------------------------------------------------------------*
       FD  TAXERR
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  TAXERR-RECORD.
           05  TAXERR-PROC-DATE             PIC X(8).
           05  TAXERR-ERR-CODE              PIC X(4).
           05  TAXERR-CUST-CODE             PIC X(7).
           05  TAXERR-ERR-TEXT              PIC X(50).
           05  FILLER                       PIC X(51).
      *----------------------------------------------------------------*
      *  NBAT040L: 処理結果ログファイル（133バイト FB）               *
      *----------------------------------------------------------------*
       FD  NBAT040L
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 133 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  NBAT040L-RECORD                  PIC X(133).
      *----------------------------------------------------------------*
      *  SELLWRK: 売付約定金額集計ワークファイル（80バイト FB）       *
      *----------------------------------------------------------------*
       FD  SELLWRK
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  SELLWRK-RECORD.
           05  SELLWRK-CUST-CODE            PIC X(7).
           05  SELLWRK-SELL-AMT             PIC 9(12)   COMP-3.
           05  SELLWRK-SELL-CNT             PIC 9(5)    COMP-3.
           05  FILLER                       PIC X(63).
      *----------------------------------------------------------------*
      *  PLWRK: 実現損益集計ワークファイル（80バイト FB）             *
      *----------------------------------------------------------------*
       FD  PLWRK
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  PLWRK-RECORD.
           05  PLWRK-CUST-CODE              PIC X(7).
           05  PLWRK-PL-AMT                 PIC S9(15)  COMP-3.
           05  PLWRK-PL-GAIN                PIC S9(15)  COMP-3.
           05  PLWRK-PL-LOSS                PIC S9(15)  COMP-3.
           05  FILLER                       PIC X(49).
      *
       WORKING-STORAGE SECTION.
      *----------------------------------------------------------------*
      *  定数定義                                                       *
      *----------------------------------------------------------------*
       01  WS-CONSTANTS.
           05  DC-STATUS-NORMAL             PIC XX    VALUE '00'.
           05  DC-STATUS-EOF                PIC XX    VALUE '10'.
           05  DC-STATUS-NOT-FOUND          PIC XX    VALUE '23'.
           05  DC-MAX-ERROR-CNT             PIC 9(3)  VALUE 100.
           05  DC-PGMID                     PIC X(7)  VALUE 'SECB040'.
           05  DC-MAX-CUST-CNT              PIC 9(6)  VALUE 500000.
           05  DC-WITH-RATE-NUM             PIC 9(1)  VALUE 3.
           05  DC-WITH-RATE-DEN             PIC 9(4)  VALUE 1000.
           05  DC-ACTUAL-RATE-NUM           PIC 9(3)  VALUE 105.
           05  DC-ACTUAL-RATE-DEN           PIC 9(5)  VALUE 10000.
           05  DC-ACCT-TYPE-WITH            PIC X(1)  VALUE '2'.
      *----------------------------------------------------------------*
      *  FILE STATUS 変数                                               *
      *----------------------------------------------------------------*
       01  WS-FILE-STATUS.
           05  WS-PLREAL-STATUS             PIC XX    VALUE SPACES.
           05  WS-COMREAL-STATUS            PIC XX    VALUE SPACES.
           05  WS-CUSTMST-STATUS            PIC XX    VALUE SPACES.
           05  WS-NBATPRM-STATUS            PIC XX    VALUE SPACES.
           05  WS-WITHCUMY-STATUS           PIC XX    VALUE SPACES.
           05  WS-TAXREAL-STATUS            PIC XX    VALUE SPACES.
           05  WS-TAXERR-STATUS             PIC XX    VALUE SPACES.
           05  WS-NBAT040L-STATUS           PIC XX    VALUE SPACES.
           05  WS-SELLWRK-STATUS            PIC XX    VALUE SPACES.
           05  WS-PLWRK-STATUS              PIC XX    VALUE SPACES.
      *----------------------------------------------------------------*
      *  EOF フラグ                                                     *
      *----------------------------------------------------------------*
       01  WS-EOF-FLAGS.
           05  WS-COMREAL-EOF               PIC X(1)  VALUE '0'.
               88  COMREAL-EOF              VALUE '1'.
               88  COMREAL-NOT-EOF          VALUE '0'.
           05  WS-PLREAL-EOF                PIC X(1)  VALUE '0'.
               88  PLREAL-EOF               VALUE '1'.
               88  PLREAL-NOT-EOF           VALUE '0'.
           05  WS-CUSTMST-EOF               PIC X(1)  VALUE '0'.
               88  CUSTMST-EOF              VALUE '1'.
               88  CUSTMST-NOT-EOF          VALUE '0'.
           05  WS-SELLWRK-EOF               PIC X(1)  VALUE '0'.
               88  SELLWRK-EOF              VALUE '1'.
               88  SELLWRK-NOT-EOF          VALUE '0'.
           05  WS-PLWRK-EOF                 PIC X(1)  VALUE '0'.
               88  PLWRK-EOF                VALUE '1'.
               88  PLWRK-NOT-EOF            VALUE '0'.
           05  WS-TAXREAL-EOF               PIC X(1)  VALUE '0'.
               88  TAXREAL-EOF              VALUE '1'.
               88  TAXREAL-NOT-EOF          VALUE '0'.
           05  WS-WITHCUMY-EOF              PIC X(1)  VALUE '0'.
               88  WITHCUMY-EOF             VALUE '1'.
               88  WITHCUMY-NOT-EOF         VALUE '0'.
      *----------------------------------------------------------------*
      *  処理パラメータ                                                 *
      *----------------------------------------------------------------*
       01  WS-PROC-PARAMS.
           05  WS-PROC-DATE                 PIC X(8)  VALUE SPACES.
           05  WS-PROC-YEAR                 PIC X(4)  VALUE SPACES.
           05  WS-MONTH-END                 PIC X(1)  VALUE '0'.
               88  WS-IS-MONTH-END          VALUE '1'.
           05  WS-YEAR-END                  PIC X(1)  VALUE '0'.
               88  WS-IS-YEAR-END           VALUE '1'.
      *----------------------------------------------------------------*
      *  処理カウンタ                                                   *
      *----------------------------------------------------------------*
       01  WS-COUNTERS.
           05  WS-CNT-COMREAL-IN            PIC 9(9)  VALUE ZERO.
           05  WS-CNT-PLREAL-IN             PIC 9(9)  VALUE ZERO.
           05  WS-CNT-CUST-IN               PIC 9(9)  VALUE ZERO.
           05  WS-CNT-TAX-OUT               PIC 9(9)  VALUE ZERO.
           05  WS-CNT-YEAREND               PIC 9(9)  VALUE ZERO.
           05  WS-CNT-ERR                   PIC 9(9)  VALUE ZERO.
      *----------------------------------------------------------------*
      *  金額集計                                                       *
      *----------------------------------------------------------------*
       01  WS-AMT-TOTALS.
           05  WS-AMT-SELL-TOTAL            PIC S9(15) COMP-3 VALUE ZERO.
           05  WS-AMT-WITH-TOTAL            PIC S9(12) COMP-3 VALUE ZERO.
           05  WS-AMT-ACTUAL-TOTAL          PIC S9(12) COMP-3 VALUE ZERO.
      *----------------------------------------------------------------*
      *  源泉徴収選択口座テーブル（メモリ展開）                        *
      *----------------------------------------------------------------*
       01  WS-CUST-TABLE.
           05  WS-CUST-TBL-CNT              PIC 9(6)  VALUE ZERO.
           05  WS-CUST-TBL-IDX              PIC 9(6)  VALUE ZERO.
           05  WS-CUST-TBL                  OCCURS 500000 TIMES
                                            INDEXED BY WS-CUST-IDX.
               10  TB-CUST-CODE             PIC X(7).
               10  TB-CUST-ACCT-TYPE        PIC X(1).
      *----------------------------------------------------------------*
      *  テーブル検索結果フラグ                                         *
      *----------------------------------------------------------------*
       01  WS-SEARCH-FLAGS.
           05  WS-CUST-FOUND-FLG            PIC X(1)  VALUE 'N'.
               88  CUST-FOUND               VALUE 'Y'.
               88  CUST-NOT-FOUND           VALUE 'N'.
      *----------------------------------------------------------------*
      *  計算作業域                                                     *
      *----------------------------------------------------------------*
       01  WS-CALC-WORK.
           05  WS-SELL-AMT-TOTAL            PIC 9(12)   COMP-3 VALUE ZERO.
           05  WS-PL-AMT-TOTAL              PIC S9(15)  COMP-3 VALUE ZERO.
           05  WS-WITHHOLDING-TAX           PIC 9(9)    COMP-3 VALUE ZERO.
           05  WS-ACTUAL-TAX                PIC 9(9)    COMP-3 VALUE ZERO.
           05  WS-OVER-UNDER-TAX            PIC S9(9)   COMP-3 VALUE ZERO.
           05  WS-CALC-WORK-AMT             PIC 9(15)   COMP-3 VALUE ZERO.
           05  WS-CALC-WORK-AMT2            PIC 9(15)   COMP-3 VALUE ZERO.
      *----------------------------------------------------------------*
      *  グループブレーク制御                                           *
      *----------------------------------------------------------------*
       01  WS-GROUP-CTRL.
           05  WS-PREV-CUST-CODE2           PIC X(7)  VALUE SPACES.
           05  WS-PREV-CUST-CODE3           PIC X(7)  VALUE SPACES.
           05  WS-AGG-SELL-AMT              PIC 9(12)   COMP-3 VALUE ZERO.
           05  WS-AGG-SELL-CNT              PIC 9(5)    COMP-3 VALUE ZERO.
           05  WS-AGG-PL-AMT               PIC S9(15)  COMP-3 VALUE ZERO.
           05  WS-AGG-PL-GAIN              PIC S9(15)  COMP-3 VALUE ZERO.
           05  WS-AGG-PL-LOSS              PIC S9(15)  COMP-3 VALUE ZERO.
      *----------------------------------------------------------------*
      *  エラー処理作業域                                               *
      *----------------------------------------------------------------*
       01  WS-ERROR-WORK.
           05  WS-ERR-CODE                  PIC X(4)  VALUE SPACES.
           05  WS-ERR-TEXT                  PIC X(50) VALUE SPACES.
           05  WS-ERR-PGMID                 PIC X(7)  VALUE SPACES.
           05  WS-ERR-DTTM                  PIC X(8)  VALUE SPACES.
      *----------------------------------------------------------------*
      *  ログ作業域                                                     *
      *----------------------------------------------------------------*
       01  WS-LOG-WORK.
           05  WS-LOG-LINE                  PIC X(133) VALUE SPACES.
           05  WS-LOG-START-TIME            PIC X(8)  VALUE SPACES.
           05  WS-LOG-END-TIME              PIC X(8)  VALUE SPACES.
           05  WS-LOG-CUST-IN               PIC Z(8)9.
           05  WS-LOG-TAX-OUT               PIC Z(8)9.
           05  WS-LOG-YEAREND               PIC Z(8)9.
           05  WS-LOG-ERR-CNT               PIC Z(8)9.
           05  WS-LOG-SELL-TOTAL            PIC Z(14)9.
           05  WS-LOG-WITH-TOTAL            PIC Z(11)9.
           05  WS-LOG-ACTUAL-TOTAL          PIC Z(11)9.
      *----------------------------------------------------------------*
      *  復帰コード                                                     *
      *----------------------------------------------------------------*
       01  WS-RETURN-CODE                   PIC 9(4)  VALUE ZERO.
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
           05  WS-HV-PROC-DATE              PIC X(8).
           05  WS-HV-PROC-YEAR              PIC X(4).
           05  WS-HV-CUST-CODE              PIC X(7).
           05  WS-HV-YEAR-SELL-AMT          PIC S9(12) COMP-3.
           05  WS-HV-YEAR-WITH-TAX          PIC S9(9)  COMP-3.
           05  WS-HV-YEAR-ACTUAL-TAX        PIC S9(9)  COMP-3.
           05  WS-HV-BIZDAY-CNT             PIC S9(9)  COMP.
           05  WS-SQLCODE-DISP              PIC S9(9)  COMP.

* Made with Bob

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
           PERFORM 3000-LOAD-CUST-TABLE
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ1: 売付約定金額の顧客別集計（COMREAL→SELLWRK） ---
           PERFORM UNTIL COMREAL-EOF
               PERFORM 4000-AGG-SELL-AMT
           END-PERFORM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    最終グループの集計結果をSELLWRKへ書出し
           IF WS-PREV-CUST-CODE2 NOT = SPACES
               PERFORM 4100-WRITE-SELLWRK
           END-IF
      *    --- フェーズ2: 実現損益の顧客別集計（PLREAL→PLWRK） ---
           PERFORM UNTIL PLREAL-EOF
               PERFORM 5000-AGG-PLREAL
           END-PERFORM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    最終グループの集計結果をPLWRKへ書出し
           IF WS-PREV-CUST-CODE3 NOT = SPACES
               PERFORM 5100-WRITE-PLWRK
           END-IF
      *    --- フェーズ3: SELLWRK/PLWRK再オープン・源泉徴収税額計算 ---
           CLOSE SELLWRK
           OPEN INPUT SELLWRK
           IF WS-SELLWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E009'                  TO WS-ERR-CODE
               MOVE 'SELLWRK REOPEN ERROR'  TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE '0'                         TO WS-SELLWRK-EOF
           CLOSE PLWRK
           OPEN INPUT PLWRK
           IF WS-PLWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E009'                  TO WS-ERR-CODE
               MOVE 'PLWRK REOPEN ERROR'    TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE '0'                         TO WS-PLWRK-EOF
      *    先読み
           READ SELLWRK
           IF WS-SELLWRK-STATUS = DC-STATUS-EOF
               SET SELLWRK-EOF              TO TRUE
           ELSE
               IF WS-SELLWRK-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E009'              TO WS-ERR-CODE
                   MOVE 'SELLWRK FIRST READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF
           READ PLWRK
           IF WS-PLWRK-STATUS = DC-STATUS-EOF
               SET PLWRK-EOF                TO TRUE
           ELSE
               IF WS-PLWRK-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E009'              TO WS-ERR-CODE
                   MOVE 'PLWRK FIRST READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF
           PERFORM UNTIL SELLWRK-EOF
               PERFORM 6000-CALC-WITHHOLDING
           END-PERFORM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ4: TAXREAL再オープン・年次累計更新 ---
           CLOSE TAXREAL
           OPEN INPUT TAXREAL
           IF WS-TAXREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E007'                  TO WS-ERR-CODE
               MOVE 'TAXREAL REOPEN ERROR'  TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE '0'                         TO WS-TAXREAL-EOF
           READ TAXREAL
           IF WS-TAXREAL-STATUS = DC-STATUS-EOF
               SET TAXREAL-EOF              TO TRUE
           ELSE
               IF WS-TAXREAL-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E007'              TO WS-ERR-CODE
                   MOVE 'TAXREAL FIRST READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF
           PERFORM UNTIL TAXREAL-EOF
               PERFORM 7000-UPDATE-WITHCUMY
           END-PERFORM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ5: 年度末処理 ---
           IF WS-IS-YEAR-END
               PERFORM 7100-YEAREND-PROCESS
               IF WS-RETURN-CODE NOT = ZERO
                   PERFORM 9100-CLOSE-FILES
                   PERFORM 9200-END-PROCESS
               END-IF
           END-IF
           PERFORM 9000-WRITE-RESULT-LOG
           PERFORM 9100-CLOSE-FILES
           PERFORM 9200-END-PROCESS.
           EXIT.
      *
      *================================================================*
      *  1000-INIT-PROCESS                                              *
      *  初期処理（時刻取得・変数初期化）                               *
      *================================================================*
       1000-INIT-PROCESS SECTION.
           ACCEPT WS-LOG-START-TIME         FROM TIME
           MOVE SPACES                      TO WS-ERR-CODE
           MOVE SPACES                      TO WS-ERR-TEXT
           MOVE ZERO                        TO WS-RETURN-CODE
           DISPLAY 'SECB040I NBAT040 START.'
                   UPON CONSOLE.
           EXIT.
      *
      *================================================================*
      *  1100-READ-NBATPRM                                              *
      *  バッチ処理パラメータ読込                                       *
      *================================================================*
       1100-READ-NBATPRM SECTION.
           OPEN INPUT NBATPRM
           IF WS-NBATPRM-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E001'                  TO WS-ERR-CODE
               MOVE 'NBATPRM OPEN ERROR'    TO WS-ERR-TEXT
               DISPLAY 'SECB040E NBATPRM OPEN ERROR STATUS='
                       WS-NBATPRM-STATUS    UPON CONSOLE
               MOVE 12                      TO WS-RETURN-CODE
               MOVE WS-RETURN-CODE          TO RETURN-CODE
               STOP RUN
           END-IF
           READ NBATPRM
           IF WS-NBATPRM-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E001'                  TO WS-ERR-CODE
               MOVE 'NBATPRM READ ERROR'    TO WS-ERR-TEXT
               DISPLAY 'SECB040E NBATPRM READ ERROR STATUS='
                       WS-NBATPRM-STATUS    UPON CONSOLE
               CLOSE NBATPRM
               MOVE 12                      TO WS-RETURN-CODE
               MOVE WS-RETURN-CODE          TO RETURN-CODE
               STOP RUN
           END-IF
           MOVE NBATPRM-PROC-DATE           TO WS-PROC-DATE
           MOVE NBATPRM-PROC-DATE(1:4)      TO WS-PROC-YEAR
           MOVE NBATPRM-MONTHEND-FLG        TO WS-MONTH-END
           MOVE NBATPRM-YEAREND-FLG         TO WS-YEAR-END
           CLOSE NBATPRM
           DISPLAY 'SECB040I PROC-DATE=' WS-PROC-DATE
                   UPON CONSOLE.
           EXIT.
      *
      *================================================================*
      *  2000-OPEN-FILES                                                *
      *  全ファイルオープン                                             *
      *================================================================*
       2000-OPEN-FILES SECTION.
           OPEN INPUT  PLREAL
           IF WS-PLREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E003'                  TO WS-ERR-CODE
               MOVE 'PLREAL OPEN ERROR'     TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN INPUT  COMREAL
           IF WS-COMREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E004'                  TO WS-ERR-CODE
               MOVE 'COMREAL OPEN ERROR'    TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN INPUT  CUSTMST
           IF WS-CUSTMST-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E005'                  TO WS-ERR-CODE
               MOVE 'CUSTMST OPEN ERROR'    TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN I-O    WITHCUMY
           IF WS-WITHCUMY-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E006'                  TO WS-ERR-CODE
               MOVE 'WITHCUMY OPEN ERROR'   TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN OUTPUT TAXREAL
           IF WS-TAXREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E007'                  TO WS-ERR-CODE
               MOVE 'TAXREAL OPEN ERROR'    TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN OUTPUT TAXERR
           IF WS-TAXERR-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E008'                  TO WS-ERR-CODE
               MOVE 'TAXERR OPEN ERROR'     TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN OUTPUT NBAT040L
           IF WS-NBAT040L-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E009'                  TO WS-ERR-CODE
               MOVE 'NBAT040L OPEN ERROR'   TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN OUTPUT SELLWRK
           IF WS-SELLWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E009'                  TO WS-ERR-CODE
               MOVE 'SELLWRK OPEN ERROR'    TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN OUTPUT PLWRK
           IF WS-PLWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E009'                  TO WS-ERR-CODE
               MOVE 'PLWRK OPEN ERROR'      TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
      *    --- COMREAL 先読み ---
           READ COMREAL
           IF WS-COMREAL-STATUS = DC-STATUS-EOF
               SET COMREAL-EOF              TO TRUE
           ELSE
               IF WS-COMREAL-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E004'              TO WS-ERR-CODE
                   MOVE 'COMREAL FIRST READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF
      *    --- PLREAL 先読み ---
           READ PLREAL
           IF WS-PLREAL-STATUS = DC-STATUS-EOF
               SET PLREAL-EOF               TO TRUE
           ELSE
               IF WS-PLREAL-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E003'              TO WS-ERR-CODE
                   MOVE 'PLREAL FIRST READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF.
           EXIT.
      *
      *================================================================*
      *  3000-LOAD-CUST-TABLE                                           *
      *  顧客マスタ読込（源泉徴収選択口座テーブル展開）                 *
      *================================================================*
       3000-LOAD-CUST-TABLE SECTION.
           MOVE ZERO                        TO WS-CUST-TBL-CNT
           PERFORM UNTIL CUSTMST-EOF
               READ CUSTMST NEXT
               IF WS-CUSTMST-STATUS = DC-STATUS-EOF
                   SET CUSTMST-EOF          TO TRUE
               ELSE
                   IF WS-CUSTMST-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E010'          TO WS-ERR-CODE
                       MOVE 'CUSTMST READ ERROR'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   ELSE
                       IF CUSTMST-WITHHOLDING
                           ADD 1            TO WS-CUST-TBL-CNT
                           IF WS-CUST-TBL-CNT > DC-MAX-CUST-CNT
                               MOVE 'E011' TO WS-ERR-CODE
                               MOVE 'CUSTMST COUNT OVER'
                                            TO WS-ERR-TEXT
                               PERFORM 9400-FILE-ERROR
                           END-IF
                           MOVE CUSTMST-CUST-CODE
                               TO TB-CUST-CODE(WS-CUST-TBL-CNT)
                           MOVE CUSTMST-ACCT-TYPE
                               TO TB-CUST-ACCT-TYPE(WS-CUST-TBL-CNT)
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           DISPLAY 'SECB040I WITHHOLDING CUST COUNT='
                   WS-CUST-TBL-CNT          UPON CONSOLE.
           EXIT.
      *
      *================================================================*
      *  4000-AGG-SELL-AMT                                              *
      *  売付約定金額の顧客別集計（COMREAL 1レコード処理）              *
      *================================================================*
       4000-AGG-SELL-AMT SECTION.
           ADD 1                            TO WS-CNT-COMREAL-IN
      *    --- 売付約定のみ処理 ---
           IF NOT COMREAL-SELL
               READ COMREAL
               IF WS-COMREAL-STATUS = DC-STATUS-EOF
                   SET COMREAL-EOF          TO TRUE
               ELSE
                   IF WS-COMREAL-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E012'          TO WS-ERR-CODE
                       MOVE 'COMREAL READ ERROR'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   END-IF
               END-IF
               EXIT
           END-IF
      *    --- グループブレーク判定 ---
           IF WS-PREV-CUST-CODE2 = SPACES
               MOVE COMREAL-CUST-CODE       TO WS-PREV-CUST-CODE2
           ELSE
               IF COMREAL-CUST-CODE NOT = WS-PREV-CUST-CODE2
                   PERFORM 4100-WRITE-SELLWRK
                   MOVE ZERO                TO WS-AGG-SELL-AMT
                   MOVE ZERO                TO WS-AGG-SELL-CNT
                   MOVE COMREAL-CUST-CODE   TO WS-PREV-CUST-CODE2
               END-IF
           END-IF
      *    --- 集計加算 ---
           ADD COMREAL-EXEC-AMT             TO WS-AGG-SELL-AMT
           ADD 1                            TO WS-AGG-SELL-CNT
      *    --- 次レコード読込 ---
           READ COMREAL
           IF WS-COMREAL-STATUS = DC-STATUS-EOF
               SET COMREAL-EOF              TO TRUE
           ELSE
               IF WS-COMREAL-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E012'              TO WS-ERR-CODE
                   MOVE 'COMREAL READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF.
           EXIT.
      *
      *================================================================*
      *  4100-WRITE-SELLWRK                                             *
      *  売付集計ワークファイル出力                                     *
      *================================================================*
       4100-WRITE-SELLWRK SECTION.
           MOVE WS-PREV-CUST-CODE2          TO SELLWRK-CUST-CODE
           MOVE WS-AGG-SELL-AMT             TO SELLWRK-SELL-AMT
           MOVE WS-AGG-SELL-CNT             TO SELLWRK-SELL-CNT
           WRITE SELLWRK-RECORD
           IF WS-SELLWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E013'                  TO WS-ERR-CODE
               MOVE 'SELLWRK WRITE ERROR'   TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF.
           EXIT.
      *
      *================================================================*
      *  5000-AGG-PLREAL                                                *
      *  実現損益の顧客別集計（PLREAL 1レコード処理）                   *
      *================================================================*
       5000-AGG-PLREAL SECTION.
           ADD 1                            TO WS-CNT-PLREAL-IN
      *    --- グループブレーク判定 ---
           IF WS-PREV-CUST-CODE3 = SPACES
               MOVE PLREAL-CUST-CODE        TO WS-PREV-CUST-CODE3
           ELSE
               IF PLREAL-CUST-CODE NOT = WS-PREV-CUST-CODE3
                   PERFORM 5100-WRITE-PLWRK
                   MOVE ZERO                TO WS-AGG-PL-AMT
                   MOVE ZERO                TO WS-AGG-PL-GAIN
                   MOVE ZERO                TO WS-AGG-PL-LOSS
                   MOVE PLREAL-CUST-CODE    TO WS-PREV-CUST-CODE3
               END-IF
           END-IF
      *    --- 集計加算 ---
           ADD PLREAL-PL-AMT                TO WS-AGG-PL-AMT
           IF PLREAL-GAIN
               ADD PLREAL-PL-AMT            TO WS-AGG-PL-GAIN
           END-IF
           IF PLREAL-LOSS
               SUBTRACT PLREAL-PL-AMT       FROM WS-AGG-PL-LOSS
           END-IF
      *    --- 次レコード読込 ---
           READ PLREAL
           IF WS-PLREAL-STATUS = DC-STATUS-EOF
               SET PLREAL-EOF               TO TRUE
           ELSE
               IF WS-PLREAL-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E015'              TO WS-ERR-CODE
                   MOVE 'PLREAL READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF.
           EXIT.
      *
      *================================================================*
      *  5100-WRITE-PLWRK                                               *
      *  実現損益集計ワークファイル出力                                 *
      *================================================================*
       5100-WRITE-PLWRK SECTION.
           MOVE WS-PREV-CUST-CODE3          TO PLWRK-CUST-CODE
           MOVE WS-AGG-PL-AMT               TO PLWRK-PL-AMT
           MOVE WS-AGG-PL-GAIN              TO PLWRK-PL-GAIN
           MOVE WS-AGG-PL-LOSS              TO PLWRK-PL-LOSS
           WRITE PLWRK-RECORD
           IF WS-PLWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E016'                  TO WS-ERR-CODE
               MOVE 'PLWRK WRITE ERROR'     TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF.
           EXIT.
      *
      *================================================================*
      *  6000-CALC-WITHHOLDING                                          *
      *  源泉徴収税額計算（SELLWRK 1レコード処理）                     *
      *================================================================*
       6000-CALC-WITHHOLDING SECTION.
      *    --- 口座種別チェック（源泉徴収選択口座のみ処理） ---
           PERFORM 6100-SEARCH-CUST-TABLE
           IF CUST-NOT-FOUND
               READ SELLWRK
               IF WS-SELLWRK-STATUS = DC-STATUS-EOF
                   SET SELLWRK-EOF          TO TRUE
               ELSE
                   IF WS-SELLWRK-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E009'          TO WS-ERR-CODE
                       MOVE 'SELLWRK READ ERROR'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   END-IF
               END-IF
               EXIT
           END-IF
      *    --- 実現損益の取得（マッチング） ---
           IF PLWRK-NOT-EOF AND
              PLWRK-CUST-CODE = SELLWRK-CUST-CODE
               MOVE PLWRK-PL-AMT            TO WS-PL-AMT-TOTAL
               READ PLWRK
               IF WS-PLWRK-STATUS = DC-STATUS-EOF
                   SET PLWRK-EOF            TO TRUE
               ELSE
                   IF WS-PLWRK-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E009'          TO WS-ERR-CODE
                       MOVE 'PLWRK READ ERROR'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   END-IF
               END-IF
           ELSE
               MOVE ZERO                    TO WS-PL-AMT-TOTAL
           END-IF
      *    --- 源泉徴収税額の計算（売付金額 × 3 ÷ 1000、円未満切り捨て） ---
           MOVE SELLWRK-SELL-AMT            TO WS-SELL-AMT-TOTAL
           COMPUTE WS-CALC-WORK-AMT =
               WS-SELL-AMT-TOTAL * DC-WITH-RATE-NUM / DC-WITH-RATE-DEN
               ON SIZE ERROR
                   MOVE 'E018'              TO WS-ERR-CODE
                   MOVE 'WITHHOLDING CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
           END-COMPUTE
           COMPUTE WS-WITHHOLDING-TAX =
               FUNCTION INTEGER(WS-CALC-WORK-AMT)
               ON SIZE ERROR
                   MOVE 'E018'              TO WS-ERR-CODE
                   MOVE 'WITHHOLDING CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
           END-COMPUTE
      *    --- 実際の譲渡益税額の計算（参考値：損益 × 105 ÷ 10000） ---
           IF WS-PL-AMT-TOTAL > ZERO
               COMPUTE WS-CALC-WORK-AMT2 =
                   WS-PL-AMT-TOTAL * DC-ACTUAL-RATE-NUM
                       / DC-ACTUAL-RATE-DEN
                   ON SIZE ERROR
                       MOVE 'E018'          TO WS-ERR-CODE
                       MOVE 'ACTUAL TAX CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
               END-COMPUTE
               COMPUTE WS-ACTUAL-TAX =
                   FUNCTION INTEGER(WS-CALC-WORK-AMT2)
                   ON SIZE ERROR
                       MOVE 'E018'          TO WS-ERR-CODE
                       MOVE 'ACTUAL TAX CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
               END-COMPUTE
           ELSE
               MOVE ZERO                    TO WS-ACTUAL-TAX
           END-IF
      *    --- 過不足額の計算（参考値） ---
           COMPUTE WS-OVER-UNDER-TAX =
               WS-WITHHOLDING-TAX - WS-ACTUAL-TAX
               ON SIZE ERROR
                   MOVE ZERO                TO WS-OVER-UNDER-TAX
           END-COMPUTE
      *    --- 税務計算結果ファイル出力 ---
           PERFORM 6200-WRITE-TAXREAL
      *    --- カウンタ・集計加算 ---
           ADD 1                            TO WS-CNT-TAX-OUT
           ADD 1                            TO WS-CNT-CUST-IN
           ADD WS-SELL-AMT-TOTAL            TO WS-AMT-SELL-TOTAL
           ADD WS-WITHHOLDING-TAX           TO WS-AMT-WITH-TOTAL
           ADD WS-ACTUAL-TAX                TO WS-AMT-ACTUAL-TOTAL
      *    --- 次レコード読込 ---
           READ SELLWRK
           IF WS-SELLWRK-STATUS = DC-STATUS-EOF
               SET SELLWRK-EOF              TO TRUE
           ELSE
               IF WS-SELLWRK-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E009'              TO WS-ERR-CODE
                   MOVE 'SELLWRK READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF.
           EXIT.
      *
      *================================================================*
      *  6100-SEARCH-CUST-TABLE                                         *
      *  源泉徴収選択口座テーブル検索（線形探索）                       *
      *================================================================*
       6100-SEARCH-CUST-TABLE SECTION.
           SET CUST-NOT-FOUND               TO TRUE
           PERFORM VARYING WS-CUST-TBL-IDX FROM 1 BY 1
                   UNTIL WS-CUST-TBL-IDX > WS-CUST-TBL-CNT
               IF TB-CUST-CODE(WS-CUST-TBL-IDX) = SELLWRK-CUST-CODE
                   SET CUST-FOUND           TO TRUE
                   STOP PERFORM
               END-IF
           END-PERFORM.
           EXIT.
      *
      *================================================================*
      *  6200-WRITE-TAXREAL                                             *
      *  税務計算結果ファイル出力                                       *
      *================================================================*
       6200-WRITE-TAXREAL SECTION.
           MOVE WS-PROC-DATE                TO TAXREAL-PROC-DATE
           MOVE SELLWRK-CUST-CODE           TO TAXREAL-CUST-CODE
           MOVE SELLWRK-SELL-CNT            TO TAXREAL-SELL-CNT
           MOVE WS-SELL-AMT-TOTAL           TO TAXREAL-SELL-AMT
           MOVE WS-PL-AMT-TOTAL             TO TAXREAL-PL-AMT
           MOVE WS-WITHHOLDING-TAX          TO TAXREAL-WITHHOLDING-TAX
           MOVE WS-ACTUAL-TAX               TO TAXREAL-ACTUAL-TAX
           MOVE WS-OVER-UNDER-TAX           TO TAXREAL-OVER-UNDER-TAX
           MOVE DC-ACCT-TYPE-WITH           TO TAXREAL-ACCT-TYPE
           WRITE TAXREAL-RECORD
           IF WS-TAXREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E018'                  TO WS-ERR-CODE
               MOVE 'TAXREAL WRITE ERROR'   TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF.
           EXIT.
      *
      *================================================================*
      *  7000-UPDATE-WITHCUMY                                           *
      *  年次源泉徴収累計ファイル更新（TAXREAL 1レコード処理）          *
      *================================================================*
       7000-UPDATE-WITHCUMY SECTION.
           MOVE TAXREAL-CUST-CODE           TO WITHCUMY-CUST-CODE
           READ WITHCUMY
           IF WS-WITHCUMY-STATUS = DC-STATUS-NORMAL
      *        既存レコード更新
               ADD TAXREAL-SELL-AMT         TO WITHCUMY-YEAR-SELL-AMT
               ADD TAXREAL-WITHHOLDING-TAX  TO WITHCUMY-YEAR-WITH-TAX
               ADD TAXREAL-ACTUAL-TAX       TO WITHCUMY-YEAR-ACTUAL-TAX
               MOVE WS-PROC-DATE            TO WITHCUMY-LAST-UPD-DATE
               REWRITE WITHCUMY-RECORD
               IF WS-WITHCUMY-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E020'              TO WS-ERR-CODE
                   MOVE 'WITHCUMY REWRITE ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           ELSE
               IF WS-WITHCUMY-STATUS = DC-STATUS-NOT-FOUND
      *            新規レコード追加
                   MOVE TAXREAL-SELL-AMT    TO WITHCUMY-YEAR-SELL-AMT
                   MOVE TAXREAL-WITHHOLDING-TAX
                                            TO WITHCUMY-YEAR-WITH-TAX
                   MOVE TAXREAL-ACTUAL-TAX  TO WITHCUMY-YEAR-ACTUAL-TAX
                   MOVE WS-PROC-DATE        TO WITHCUMY-FIRST-DATE
                   MOVE WS-PROC-DATE        TO WITHCUMY-LAST-UPD-DATE
                   WRITE WITHCUMY-RECORD
                   IF WS-WITHCUMY-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E021'          TO WS-ERR-CODE
                       MOVE 'WITHCUMY WRITE ERROR'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   END-IF
               ELSE
                   MOVE 'E022'              TO WS-ERR-CODE
                   MOVE 'WITHCUMY VSAM ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF
      *    --- 次レコード読込 ---
           READ TAXREAL
           IF WS-TAXREAL-STATUS = DC-STATUS-EOF
               SET TAXREAL-EOF              TO TRUE
           ELSE
               IF WS-TAXREAL-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E019'              TO WS-ERR-CODE
                   MOVE 'TAXREAL READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF.
           EXIT.
      *
      *================================================================*
      *  7100-YEAREND-PROCESS                                           *
      *  年度末処理（DB2登録・ゼロクリア）                              *
      *================================================================*
       7100-YEAREND-PROCESS SECTION.
           DISPLAY 'SECB040I YEAR-END PROCESS START. YEAR='
                   WS-PROC-YEAR             UPON CONSOLE
      *    --- WITHCUMY全件読込・DB2 INSERT ---
           MOVE SPACES                      TO WITHCUMY-CUST-CODE
           START WITHCUMY KEY >= WITHCUMY-CUST-CODE
           PERFORM UNTIL WS-WITHCUMY-STATUS = DC-STATUS-EOF
               READ WITHCUMY NEXT
               IF WS-WITHCUMY-STATUS = DC-STATUS-EOF
                   CONTINUE
               ELSE
                   IF WS-WITHCUMY-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E024'          TO WS-ERR-CODE
                       MOVE 'WITHCUMY READ(YEAREND) ERROR'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   ELSE
      *                DB2 T_WITHHOLDING_YEAR へ INSERT
                       MOVE WS-PROC-YEAR    TO WS-HV-PROC-YEAR
                       MOVE WITHCUMY-CUST-CODE
                                            TO WS-HV-CUST-CODE
                       MOVE WITHCUMY-YEAR-SELL-AMT
                                            TO WS-HV-YEAR-SELL-AMT
                       MOVE WITHCUMY-YEAR-WITH-TAX
                                            TO WS-HV-YEAR-WITH-TAX
                       MOVE WITHCUMY-YEAR-ACTUAL-TAX
                                            TO WS-HV-YEAR-ACTUAL-TAX
                       MOVE WS-PROC-DATE    TO WS-HV-PROC-DATE
                       EXEC SQL
                           INSERT INTO T_WITHHOLDING_YEAR (
                               PROC_YEAR,
                               CUST_CODE,
                               YEAR_SELL_AMT,
                               YEAR_WITHHOLDING,
                               YEAR_ACTUAL_TAX,
                               CREATE_DATE
                           ) VALUES (
                               :WS-HV-PROC-YEAR,
                               :WS-HV-CUST-CODE,
                               :WS-HV-YEAR-SELL-AMT,
                               :WS-HV-YEAR-WITH-TAX,
                               :WS-HV-YEAR-ACTUAL-TAX,
                               :WS-HV-PROC-DATE
                           )
                       END-EXEC
                       IF SQLCODE < 0
                           MOVE 'E301'      TO WS-ERR-CODE
                           MOVE 'T_WITHHOLDING_YEAR INSERT ERROR'
                                            TO WS-ERR-TEXT
                           MOVE SQLCODE     TO WS-SQLCODE-DISP
                           PERFORM 9300-DB-ERROR
                       END-IF
      *                年次累計フィールドをゼロクリア
                       MOVE ZERO            TO WITHCUMY-YEAR-SELL-AMT
                       MOVE ZERO            TO WITHCUMY-YEAR-WITH-TAX
                       MOVE ZERO            TO WITHCUMY-YEAR-ACTUAL-TAX
                       MOVE SPACES          TO WITHCUMY-FIRST-DATE
                       MOVE WS-PROC-DATE    TO WITHCUMY-LAST-UPD-DATE
                       REWRITE WITHCUMY-RECORD
                       IF WS-WITHCUMY-STATUS NOT = DC-STATUS-NORMAL
                           MOVE 'E024'      TO WS-ERR-CODE
                           MOVE 'WITHCUMY REWRITE(CLEAR) ERROR'
                                            TO WS-ERR-TEXT
                           PERFORM 9400-FILE-ERROR
                       ELSE
                           ADD 1            TO WS-CNT-YEAREND
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           DISPLAY 'SECB040I YEAR-END PROCESS COMPLETE. YEAR='
                   WS-PROC-YEAR ' CNT=' WS-CNT-YEAREND
                   UPON CONSOLE.
           EXIT.
      *
      *================================================================*
      *  9000-WRITE-RESULT-LOG                                          *
      *  処理結果ログ出力                                               *
      *================================================================*
       9000-WRITE-RESULT-LOG SECTION.
           ACCEPT WS-LOG-END-TIME           FROM TIME
           MOVE SPACES                      TO WS-LOG-LINE
           STRING '*** SECB040 処理結果 ***'
                  DELIMITED SIZE            INTO WS-LOG-LINE
           WRITE NBAT040L-RECORD            FROM WS-LOG-LINE
           MOVE SPACES                      TO WS-LOG-LINE
           STRING '処理日付='               DELIMITED SIZE
                  WS-PROC-DATE              DELIMITED SIZE
                  ' 開始='                  DELIMITED SIZE
                  WS-LOG-START-TIME         DELIMITED SIZE
                  ' 終了='                  DELIMITED SIZE
                  WS-LOG-END-TIME           DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT040L-RECORD            FROM WS-LOG-LINE
           MOVE SPACES                      TO WS-LOG-LINE
           MOVE WS-CNT-CUST-IN              TO WS-LOG-CUST-IN
           MOVE WS-CNT-TAX-OUT              TO WS-LOG-TAX-OUT
           STRING '処理顧客数='             DELIMITED SIZE
                  WS-LOG-CUST-IN            DELIMITED SIZE
                  ' 税務計算出力='          DELIMITED SIZE
                  WS-LOG-TAX-OUT            DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT040L-RECORD            FROM WS-LOG-LINE
           MOVE SPACES                      TO WS-LOG-LINE
           MOVE WS-AMT-SELL-TOTAL           TO WS-LOG-SELL-TOTAL
           MOVE WS-AMT-WITH-TOTAL           TO WS-LOG-WITH-TOTAL
           MOVE WS-AMT-ACTUAL-TOTAL         TO WS-LOG-ACTUAL-TOTAL
           STRING '売付金額合計='           DELIMITED SIZE
                  WS-LOG-SELL-TOTAL         DELIMITED SIZE
                  ' 源泉徴収合計='          DELIMITED SIZE
                  WS-LOG-WITH-TOTAL         DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT040L-RECORD            FROM WS-LOG-LINE
           MOVE SPACES                      TO WS-LOG-LINE
           STRING '実際の税額合計(参考)='   DELIMITED SIZE
                  WS-LOG-ACTUAL-TOTAL       DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT040L-RECORD            FROM WS-LOG-LINE
           MOVE SPACES                      TO WS-LOG-LINE
           MOVE WS-CNT-YEAREND              TO WS-LOG-YEAREND
           MOVE WS-CNT-ERR                  TO WS-LOG-ERR-CNT
           STRING '年次確定='               DELIMITED SIZE
                  WS-LOG-YEAREND            DELIMITED SIZE
                  ' エラー='                DELIMITED SIZE
                  WS-LOG-ERR-CNT            DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT040L-RECORD            FROM WS-LOG-LINE.
           EXIT.
      *
      *================================================================*
      *  9100-CLOSE-FILES                                               *
      *  全ファイルクローズ                                             *
      *================================================================*
       9100-CLOSE-FILES SECTION.
           CLOSE PLREAL
                 COMREAL
                 CUSTMST
                 WITHCUMY
                 TAXREAL
                 TAXERR
                 NBAT040L
                 SELLWRK
                 PLWRK.
           EXIT.
      *
      *================================================================*
      *  9200-END-PROCESS                                               *
      *  終了処理（復帰コード設定・STOP RUN）                           *
      *================================================================*
       9200-END-PROCESS SECTION.
           EVALUATE TRUE
               WHEN WS-CNT-ERR > DC-MAX-ERROR-CNT
                   MOVE 12                  TO WS-RETURN-CODE
               WHEN WS-CNT-ERR > ZERO
                   MOVE 8                   TO WS-RETURN-CODE
               WHEN OTHER
                   MOVE 0                   TO WS-RETURN-CODE
           END-EVALUATE
           MOVE WS-RETURN-CODE              TO RETURN-CODE
           EVALUATE WS-RETURN-CODE
               WHEN 0
                   DISPLAY 'SECB040I NBAT040 NORMAL END. DATE='
                           WS-PROC-DATE ' RC=0000'
                           UPON CONSOLE
               WHEN 8
                   DISPLAY 'SECB040E NBAT040 ERROR END. DATE='
                           WS-PROC-DATE ' RC=0008'
                           UPON CONSOLE
               WHEN OTHER
                   DISPLAY 'SECB040A NBAT040 ABEND. DATE='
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
           DISPLAY 'SECB040E DB2 ERROR SQLCODE='
                   WS-SQLCODE-DISP
                   ' ERRCODE=' WS-ERR-CODE
                   UPON CONSOLE
           PERFORM 9100-CLOSE-FILES
           MOVE 12                          TO WS-RETURN-CODE
           MOVE WS-RETURN-CODE              TO RETURN-CODE
           STOP RUN.
           EXIT.
      *
      *================================================================*
      *  9400-FILE-ERROR                                                *
      *  ファイルエラー処理（RC=12）                                    *
      *================================================================*
       9400-FILE-ERROR SECTION.
           DISPLAY 'SECB040E FILE ERROR ERRCODE='
                   WS-ERR-CODE
                   ' ' WS-ERR-TEXT
                   UPON CONSOLE
           PERFORM 9100-CLOSE-FILES
           MOVE 12                          TO WS-RETURN-CODE
           MOVE WS-RETURN-CODE              TO RETURN-CODE
           STOP RUN.
           EXIT.
      *
      *================================================================*
      *  9900-ABEND-PROCESS                                             *
      *  異常終了処理（RC=16）                                          *
      *================================================================*
       9900-ABEND-PROCESS SECTION.
           DISPLAY 'SECB040A ABEND ' WS-ERR-CODE
                   UPON CONSOLE
           PERFORM 9100-CLOSE-FILES
           MOVE 16                          TO WS-RETURN-CODE
           MOVE WS-RETURN-CODE              TO RETURN-CODE
           STOP RUN.
           EXIT.
