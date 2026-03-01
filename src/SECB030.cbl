      *================================================================*
      *  プログラムID  : SECB030                                      *
      *  プログラム名  : 手数料計算処理                               *
      *  システム名    : 証券基幹システム 夜間バッチサブシステム       *
      *  サブシステム  : NBAT030                                      *
      *----------------------------------------------------------------*
      *  機能概要      :                                               *
      *    約定情報ファイル（COMMST）を入力とし、大蔵省令第60号に     *
      *    基づく手数料計算を行い、手数料計算結果ファイル（COMREAL）  *
      *    および手数料集計ファイル（COMAGG）を出力する。             *
      *    消費税（3%）を加算した手数料合計額および受渡金額を算出し、 *
      *    約定情報ファイルの手数料計算済みフラグを更新する。         *
      *----------------------------------------------------------------*
      *  入力ファイル  :                                               *
      *    YAKJIN  : 約定情報ファイル（KSDS）                         *
      *    COMMST  : 手数料計算対象約定ファイル（120バイト FB）       *
      *    NBATPRM : バッチ処理パラメータファイル（80バイト FB）      *
      *  出力ファイル  :                                               *
      *    COMREAL : 手数料計算結果ファイル（160バイト FB）           *
      *    COMAGG  : 手数料集計ファイル（80バイト FB）                *
      *    COMERR  : 手数料計算エラーファイル（120バイト FB）         *
      *    NBAT030L: 処理結果ログファイル（133バイト FB）             *
      *    COMSWRK : 手数料計算ソートワークファイル（160バイト FB）   *
      *----------------------------------------------------------------*
      *  DB2テーブル   :                                               *
      *    T_BIZDAY    : 営業日マスタ（SELECT）                       *
      *----------------------------------------------------------------*
      *  作成日        : 1993/04/01                                    *
      *  作成者        : システム開発部                               *
      *  バージョン    : 1.0                                           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID.    SECB030.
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
      *  YAKJIN: 約定情報ファイル（KSDS）                             *
      *----------------------------------------------------------------*
           SELECT YAKJIN
               ASSIGN TO YAKJIN
               ORGANIZATION IS INDEXED
               ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS YAKJIN-KEY
               FILE STATUS IS WS-YAKJIN-STATUS.
      *----------------------------------------------------------------*
      *  COMMST: 手数料計算対象約定ファイル（120バイト FB）           *
      *----------------------------------------------------------------*
           SELECT COMMST
               ASSIGN TO COMMST
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-COMMST-STATUS.
      *----------------------------------------------------------------*
      *  NBATPRM: バッチ処理パラメータファイル（80バイト FB）         *
      *----------------------------------------------------------------*
           SELECT NBATPRM
               ASSIGN TO NBATPRM
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-NBATPRM-STATUS.
      *----------------------------------------------------------------*
      *  COMREAL: 手数料計算結果ファイル（160バイト FB）              *
      *----------------------------------------------------------------*
           SELECT COMREAL
               ASSIGN TO COMREAL
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-COMREAL-STATUS.
      *----------------------------------------------------------------*
      *  COMAGG: 手数料集計ファイル（80バイト FB）                    *
      *----------------------------------------------------------------*
           SELECT COMAGG
               ASSIGN TO COMAGG
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-COMAGG-STATUS.
      *----------------------------------------------------------------*
      *  COMERR: 手数料計算エラーファイル（120バイト FB）             *
      *----------------------------------------------------------------*
           SELECT COMERR
               ASSIGN TO COMERR
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-COMERR-STATUS.
      *----------------------------------------------------------------*
      *  NBAT030L: 処理結果ログファイル（133バイト FB）               *
      *----------------------------------------------------------------*
           SELECT NBAT030L
               ASSIGN TO NBAT030L
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-NBAT030L-STATUS.
      *----------------------------------------------------------------*
      *  COMSWRK: 手数料計算ソートワークファイル（160バイト FB）      *
      *----------------------------------------------------------------*
           SELECT COMSWRK
               ASSIGN TO COMSWRK
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE IS SEQUENTIAL
               FILE STATUS IS WS-COMSWRK-STATUS.
      *
      *================================================================*
      *  DATA DIVISION                                                 *
      *================================================================*
       DATA DIVISION.
       FILE SECTION.
      *----------------------------------------------------------------*
      *  YAKJIN: 約定情報ファイル（KSDS）                             *
      *----------------------------------------------------------------*
       FD  YAKJIN
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  YAKJIN-RECORD.
           05  YAKJIN-KEY.
               10  YAKJIN-CUST-CODE         PIC X(7).
               10  YAKJIN-EXEC-NO           PIC X(10).
           05  YAKJIN-EXEC-DATE             PIC X(8).
           05  YAKJIN-DELIV-DATE            PIC X(8).
           05  YAKJIN-STK-CODE              PIC X(6).
           05  YAKJIN-BAIBAI-KBN            PIC X(1).
               88  YAKJIN-BUY               VALUE '1'.
               88  YAKJIN-SELL              VALUE '2'.
           05  YAKJIN-TORIHIKI-KBN          PIC X(1).
               88  YAKJIN-GENBUTSU          VALUE '1'.
           05  YAKJIN-EXEC-QTY              PIC 9(7)    COMP-3.
           05  YAKJIN-EXEC-PRICE            PIC 9(7)V99 COMP-3.
           05  YAKJIN-EXEC-AMT              PIC 9(12)   COMP-3.
           05  YAKJIN-STATUS                PIC X(1).
               88  YAKJIN-KAKUTEI           VALUE '1'.
           05  YAKJIN-COMM-CALC-FLG         PIC X(1).
               88  YAKJIN-COMM-DONE         VALUE '1'.
               88  YAKJIN-COMM-UNDONE       VALUE '0'.
           05  YAKJIN-ACCT-KBN              PIC X(1).
           05  FILLER                       PIC X(42).
      *----------------------------------------------------------------*
      *  COMMST: 手数料計算対象約定ファイル（120バイト FB）           *
      *----------------------------------------------------------------*
       FD  COMMST
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  COMMST-RECORD.
           05  COMMST-CUST-CODE             PIC X(7).
           05  COMMST-EXEC-NO               PIC X(10).
           05  COMMST-EXEC-DATE             PIC X(8).
           05  COMMST-DELIV-DATE            PIC X(8).
           05  COMMST-STK-CODE              PIC X(6).
           05  COMMST-BAIBAI-KBN            PIC X(1).
               88  COMMST-BUY               VALUE '1'.
               88  COMMST-SELL              VALUE '2'.
           05  COMMST-TORIHIKI-KBN          PIC X(1).
           05  COMMST-EXEC-QTY              PIC 9(7)    COMP-3.
           05  COMMST-EXEC-PRICE            PIC 9(7)V99 COMP-3.
           05  COMMST-EXEC-AMT              PIC 9(12)   COMP-3.
           05  COMMST-ACCT-KBN              PIC X(1).
           05  FILLER                       PIC X(48).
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
      *  COMAGG: 手数料集計ファイル（80バイト FB）                    *
      *----------------------------------------------------------------*
       FD  COMAGG
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 80 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  COMAGG-RECORD.
           05  COMAGG-CUST-CODE             PIC X(7).
           05  COMAGG-PROC-DATE             PIC X(8).
           05  COMAGG-EXEC-CNT              PIC 9(5)    COMP-3.
           05  COMAGG-EXEC-AMT-TOTAL        PIC 9(12)   COMP-3.
           05  COMAGG-COMM-AMT-TOTAL        PIC 9(9)    COMP-3.
           05  COMAGG-TAX-AMT-TOTAL         PIC 9(7)    COMP-3.
           05  COMAGG-COMM-TAX-TOTAL        PIC 9(9)    COMP-3.
           05  COMAGG-BUY-AMT-TOTAL         PIC 9(12)   COMP-3.
           05  COMAGG-SELL-AMT-TOTAL        PIC 9(12)   COMP-3.
           05  FILLER                       PIC X(14).
      *----------------------------------------------------------------*
      *  COMERR: 手数料計算エラーファイル（120バイト FB）             *
      *----------------------------------------------------------------*
       FD  COMERR
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 120 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  COMERR-RECORD.
           05  COMERR-PROC-DATE             PIC X(8).
           05  COMERR-ERR-CODE              PIC X(4).
           05  COMERR-CUST-CODE             PIC X(7).
           05  COMERR-EXEC-NO               PIC X(10).
           05  COMERR-ERR-TEXT              PIC X(50).
           05  FILLER                       PIC X(41).
      *----------------------------------------------------------------*
      *  NBAT030L: 処理結果ログファイル（133バイト FB）               *
      *----------------------------------------------------------------*
       FD  NBAT030L
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 133 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  NBAT030L-RECORD                  PIC X(133).
      *----------------------------------------------------------------*
      *  COMSWRK: 手数料計算ソートワークファイル（160バイト FB）      *
      *----------------------------------------------------------------*
       FD  COMSWRK
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 160 CHARACTERS
           LABEL RECORDS ARE STANDARD.
       01  COMSWRK-RECORD.
           05  COMSWRK-CUST-CODE            PIC X(7).
           05  COMSWRK-EXEC-NO              PIC X(10).
           05  COMSWRK-STK-CODE             PIC X(6).
           05  COMSWRK-EXEC-DATE            PIC X(8).
           05  COMSWRK-DELIV-DATE           PIC X(8).
           05  COMSWRK-BAIBAI-KBN           PIC X(1).
           05  COMSWRK-TORIHIKI-KBN         PIC X(1).
           05  COMSWRK-EXEC-AMT             PIC 9(12)   COMP-3.
           05  COMSWRK-COMM-KBN             PIC X(1).
           05  COMSWRK-COMM-RATE            PIC 9(3)V99 COMP-3.
           05  COMSWRK-COMM-CALC-AMT        PIC 9(7)    COMP-3.
           05  COMSWRK-MIN-COMM-FLG         PIC X(1).
           05  COMSWRK-COMM-AMT             PIC 9(7)    COMP-3.
           05  COMSWRK-TAX-RATE             PIC 9(1)V99 COMP-3.
           05  COMSWRK-TAX-AMT              PIC 9(5)    COMP-3.
           05  COMSWRK-COMM-TAX-AMT         PIC 9(7)    COMP-3.
           05  COMSWRK-DELIV-AMT            PIC S9(12)  COMP-3.
           05  COMSWRK-ACCT-KBN             PIC X(1).
           05  FILLER                       PIC X(51).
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
           05  DC-PGMID                     PIC X(7)  VALUE 'SECB030'.
           05  DC-MIN-COMM-AMT              PIC 9(5)  VALUE 1000.
           05  DC-TAX-RATE                  PIC 9(1)V99 VALUE 3.00.
           05  DC-COMM-TBL-MAX              PIC 9(2)  VALUE 9.
           05  DC-MIN-COMM-FLG-ON           PIC X(1)  VALUE '1'.
           05  DC-MIN-COMM-FLG-OFF          PIC X(1)  VALUE '0'.
      *----------------------------------------------------------------*
      *  FILE STATUS 変数                                               *
      *----------------------------------------------------------------*
       01  WS-FILE-STATUS.
           05  WS-YAKJIN-STATUS             PIC XX    VALUE SPACES.
           05  WS-COMMST-STATUS             PIC XX    VALUE SPACES.
           05  WS-NBATPRM-STATUS            PIC XX    VALUE SPACES.
           05  WS-COMREAL-STATUS            PIC XX    VALUE SPACES.
           05  WS-COMAGG-STATUS             PIC XX    VALUE SPACES.
           05  WS-COMERR-STATUS             PIC XX    VALUE SPACES.
           05  WS-NBAT030L-STATUS           PIC XX    VALUE SPACES.
           05  WS-COMSWRK-STATUS            PIC XX    VALUE SPACES.
      *----------------------------------------------------------------*
      *  EOF フラグ                                                     *
      *----------------------------------------------------------------*
       01  WS-EOF-FLAGS.
           05  WS-COMMST-EOF                PIC X(1)  VALUE '0'.
               88  COMMST-EOF               VALUE '1'.
               88  COMMST-NOT-EOF           VALUE '0'.
           05  WS-COMSWRK-EOF               PIC X(1)  VALUE '0'.
               88  COMSWRK-EOF              VALUE '1'.
               88  COMSWRK-NOT-EOF          VALUE '0'.
      *----------------------------------------------------------------*
      *  処理パラメータ                                                 *
      *----------------------------------------------------------------*
       01  WS-PROC-PARAMS.
           05  WS-PROC-DATE                 PIC X(8)  VALUE SPACES.
           05  WS-MONTH-END                 PIC X(1)  VALUE '0'.
               88  WS-IS-MONTH-END          VALUE '1'.
           05  WS-YEAR-END                  PIC X(1)  VALUE '0'.
               88  WS-IS-YEAR-END           VALUE '1'.
      *----------------------------------------------------------------*
      *  処理カウンタ                                                   *
      *----------------------------------------------------------------*
       01  WS-COUNTERS.
           05  WS-CNT-COMMST-IN             PIC 9(9)  VALUE ZERO.
           05  WS-CNT-COMREAL-OUT           PIC 9(9)  VALUE ZERO.
           05  WS-CNT-COMAGG-OUT            PIC 9(9)  VALUE ZERO.
           05  WS-CNT-YAKJIN-UPD            PIC 9(9)  VALUE ZERO.
           05  WS-CNT-MIN-COMM              PIC 9(9)  VALUE ZERO.
           05  WS-CNT-ERR                   PIC 9(9)  VALUE ZERO.
      *----------------------------------------------------------------*
      *  手数料率テーブル（大蔵省令第60号 9区分）                      *
      *----------------------------------------------------------------*
       01  WS-COMM-RATE-TABLE.
           05  WS-COMM-TBL                  OCCURS 9 TIMES
                                            INDEXED BY WS-COMM-IDX.
               10  TB-COMM-LIMIT-AMT        PIC 9(12) COMP-3.
               10  TB-COMM-RATE             PIC 9(3)V99 COMP-3.
               10  TB-COMM-FIXED-AMT        PIC 9(7)  COMP-3.
               10  TB-COMM-KBN              PIC X(1).
      *----------------------------------------------------------------*
      *  計算作業域                                                     *
      *----------------------------------------------------------------*
       01  WS-CALC-WORK.
           05  WS-EXEC-AMT                  PIC 9(12)   COMP-3 VALUE ZERO.
           05  WS-COMM-CALC-AMT             PIC 9(12)   COMP-3 VALUE ZERO.
           05  WS-COMM-AMT                  PIC 9(7)    COMP-3 VALUE ZERO.
           05  WS-TAX-AMT                   PIC 9(5)    COMP-3 VALUE ZERO.
           05  WS-COMM-TAX-AMT              PIC 9(7)    COMP-3 VALUE ZERO.
           05  WS-DELIV-AMT                 PIC S9(12)  COMP-3 VALUE ZERO.
           05  WS-COMM-RATE-WORK            PIC 9(3)V99 COMP-3 VALUE ZERO.
           05  WS-COMM-FIXED-WORK           PIC 9(7)    COMP-3 VALUE ZERO.
           05  WS-COMM-KBN-WORK             PIC X(1)    VALUE SPACES.
           05  WS-MIN-COMM-FLG              PIC X(1)    VALUE '0'.
               88  WS-MIN-COMM-APPLIED      VALUE '1'.
               88  WS-MIN-COMM-NOT-APPLIED  VALUE '0'.
           05  WS-CALC-WORK-AMT             PIC 9(15)   COMP-3 VALUE ZERO.
           05  WS-CALC-WORK-AMT2            PIC 9(15)   COMP-3 VALUE ZERO.
           05  WS-COMM-IDX-WORK             PIC 9(2)    VALUE ZERO.
      *----------------------------------------------------------------*
      *  グループブレーク制御（顧客別集計用）                          *
      *----------------------------------------------------------------*
       01  WS-GROUP-CTRL.
           05  WS-PREV-CUST-CODE            PIC X(7)  VALUE SPACES.
           05  WS-CURR-CUST-CODE            PIC X(7)  VALUE SPACES.
      *----------------------------------------------------------------*
      *  顧客別集計作業域                                               *
      *----------------------------------------------------------------*
       01  WS-AGG-WORK.
           05  WS-AGG-EXEC-CNT              PIC 9(5)    COMP-3 VALUE ZERO.
           05  WS-AGG-EXEC-AMT-TOTAL        PIC 9(12)   COMP-3 VALUE ZERO.
           05  WS-AGG-COMM-AMT-TOTAL        PIC 9(9)    COMP-3 VALUE ZERO.
           05  WS-AGG-TAX-AMT-TOTAL         PIC 9(7)    COMP-3 VALUE ZERO.
           05  WS-AGG-COMM-TAX-TOTAL        PIC 9(9)    COMP-3 VALUE ZERO.
           05  WS-AGG-BUY-AMT-TOTAL         PIC 9(12)   COMP-3 VALUE ZERO.
           05  WS-AGG-SELL-AMT-TOTAL        PIC 9(12)   COMP-3 VALUE ZERO.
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
           05  WS-LOG-COMMST-IN             PIC Z(8)9.
           05  WS-LOG-COMREAL-OUT           PIC Z(8)9.
           05  WS-LOG-COMAGG-OUT            PIC Z(8)9.
           05  WS-LOG-YAKJIN-UPD            PIC Z(8)9.
           05  WS-LOG-MIN-COMM              PIC Z(8)9.
           05  WS-LOG-ERR-CNT               PIC Z(8)9.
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
           05  WS-HV-DELIV-DATE             PIC X(8).
           05  WS-HV-BIZDAY-CNT             PIC S9(9) COMP.
           05  WS-SQLCODE-DISP              PIC S9(9) COMP.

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
           PERFORM 3000-INIT-COMM-TABLE
      *    --- フェーズ1: COMMST読込・手数料計算・COMSWRK出力 ---
           PERFORM UNTIL COMMST-EOF
               PERFORM 4000-CALC-COMMISSION
           END-PERFORM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ2: COMSWRK再オープン・COMREAL/COMAGG出力 ---
           CLOSE COMSWRK
           OPEN INPUT COMSWRK
           IF WS-COMSWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E011'                  TO WS-ERR-CODE
               MOVE 'COMSWRK REOPEN ERROR'
                                            TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE '0'                         TO WS-COMSWRK-EOF
           PERFORM UNTIL COMSWRK-EOF
               PERFORM 5000-OUTPUT-RESULT
           END-PERFORM
           IF WS-RETURN-CODE NOT = ZERO
               PERFORM 9100-CLOSE-FILES
               PERFORM 9200-END-PROCESS
           END-IF
      *    --- フェーズ3: 最終顧客の集計出力 ---
           IF WS-PREV-CUST-CODE NOT = SPACES
               PERFORM 5200-WRITE-COMAGG
           END-IF
      *    --- フェーズ4: 処理結果ログ出力 ---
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
           DISPLAY 'SECB030I NBAT030 START.'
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
               DISPLAY 'SECB030E NBATPRM OPEN ERROR STATUS='
                       WS-NBATPRM-STATUS    UPON CONSOLE
               MOVE 12                      TO WS-RETURN-CODE
               MOVE WS-RETURN-CODE          TO RETURN-CODE
               STOP RUN
           END-IF
           READ NBATPRM
           IF WS-NBATPRM-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E002'                  TO WS-ERR-CODE
               MOVE 'NBATPRM READ ERROR'    TO WS-ERR-TEXT
               DISPLAY 'SECB030E NBATPRM READ ERROR STATUS='
                       WS-NBATPRM-STATUS    UPON CONSOLE
               CLOSE NBATPRM
               MOVE 12                      TO WS-RETURN-CODE
               MOVE WS-RETURN-CODE          TO RETURN-CODE
               STOP RUN
           END-IF
           MOVE NBATPRM-PROC-DATE           TO WS-PROC-DATE
           MOVE NBATPRM-MONTHEND-FLG        TO WS-MONTH-END
           MOVE NBATPRM-YEAREND-FLG         TO WS-YEAR-END
           CLOSE NBATPRM
           DISPLAY 'SECB030I PROC-DATE=' WS-PROC-DATE
                   UPON CONSOLE.
           EXIT.
      *
      *================================================================*
      *  2000-OPEN-FILES                                                *
      *  全ファイルオープン                                             *
      *================================================================*
       2000-OPEN-FILES SECTION.
           OPEN INPUT  COMMST
           IF WS-COMMST-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E003'                  TO WS-ERR-CODE
               MOVE 'COMMST OPEN ERROR'     TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN I-O    YAKJIN
           IF WS-YAKJIN-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E004'                  TO WS-ERR-CODE
               MOVE 'YAKJIN OPEN ERROR'     TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN OUTPUT COMREAL
           IF WS-COMREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E005'                  TO WS-ERR-CODE
               MOVE 'COMREAL OPEN ERROR'    TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN OUTPUT COMAGG
           IF WS-COMAGG-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E006'                  TO WS-ERR-CODE
               MOVE 'COMAGG OPEN ERROR'     TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN OUTPUT COMERR
           IF WS-COMERR-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E007'                  TO WS-ERR-CODE
               MOVE 'COMERR OPEN ERROR'     TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN OUTPUT NBAT030L
           IF WS-NBAT030L-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E008'                  TO WS-ERR-CODE
               MOVE 'NBAT030L OPEN ERROR'   TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           OPEN OUTPUT COMSWRK
           IF WS-COMSWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E009'                  TO WS-ERR-CODE
               MOVE 'COMSWRK OPEN ERROR'    TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
      *    --- COMMST 先読み ---
           READ COMMST
           IF WS-COMMST-STATUS = DC-STATUS-EOF
               SET COMMST-EOF               TO TRUE
           ELSE
               IF WS-COMMST-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E010'              TO WS-ERR-CODE
                   MOVE 'COMMST FIRST READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF.
           EXIT.
      *
      *================================================================*
      *  3000-INIT-COMM-TABLE                                           *
      *  手数料率テーブル初期化（大蔵省令第60号）                      *
      *================================================================*
       3000-INIT-COMM-TABLE SECTION.
      *    区分1: ～100万円  1.150% + 0円
           MOVE 1000000                     TO TB-COMM-LIMIT-AMT(1)
           MOVE 1.15                        TO TB-COMM-RATE(1)
           MOVE 0                           TO TB-COMM-FIXED-AMT(1)
           MOVE '1'                         TO TB-COMM-KBN(1)
      *    区分2: ～300万円  0.900% + 2,500円
           MOVE 3000000                     TO TB-COMM-LIMIT-AMT(2)
           MOVE 0.90                        TO TB-COMM-RATE(2)
           MOVE 2500                        TO TB-COMM-FIXED-AMT(2)
           MOVE '2'                         TO TB-COMM-KBN(2)
      *    区分3: ～500万円  0.700% + 8,500円
           MOVE 5000000                     TO TB-COMM-LIMIT-AMT(3)
           MOVE 0.70                        TO TB-COMM-RATE(3)
           MOVE 8500                        TO TB-COMM-FIXED-AMT(3)
           MOVE '3'                         TO TB-COMM-KBN(3)
      *    区分4: ～1,000万円  0.575% + 14,750円
           MOVE 10000000                    TO TB-COMM-LIMIT-AMT(4)
           MOVE 0.575                       TO TB-COMM-RATE(4)
           MOVE 14750                       TO TB-COMM-FIXED-AMT(4)
           MOVE '4'                         TO TB-COMM-KBN(4)
      *    区分5: ～3,000万円  0.375% + 34,750円
           MOVE 30000000                    TO TB-COMM-LIMIT-AMT(5)
           MOVE 0.375                       TO TB-COMM-RATE(5)
           MOVE 34750                       TO TB-COMM-FIXED-AMT(5)
           MOVE '5'                         TO TB-COMM-KBN(5)
      *    区分6: ～5,000万円  0.275% + 64,750円
           MOVE 50000000                    TO TB-COMM-LIMIT-AMT(6)
           MOVE 0.275                       TO TB-COMM-RATE(6)
           MOVE 64750                       TO TB-COMM-FIXED-AMT(6)
           MOVE '6'                         TO TB-COMM-KBN(6)
      *    区分7: ～1億円  0.200% + 99,750円
           MOVE 100000000                   TO TB-COMM-LIMIT-AMT(7)
           MOVE 0.200                       TO TB-COMM-RATE(7)
           MOVE 99750                       TO TB-COMM-FIXED-AMT(7)
           MOVE '7'                         TO TB-COMM-KBN(7)
      *    区分8: ～3億円  0.150% + 149,750円
           MOVE 300000000                   TO TB-COMM-LIMIT-AMT(8)
           MOVE 0.150                       TO TB-COMM-RATE(8)
           MOVE 149750                      TO TB-COMM-FIXED-AMT(8)
           MOVE '8'                         TO TB-COMM-KBN(8)
      *    区分9: 3億円超  0.100% + 299,750円
           MOVE 999999999999                TO TB-COMM-LIMIT-AMT(9)
           MOVE 0.100                       TO TB-COMM-RATE(9)
           MOVE 299750                      TO TB-COMM-FIXED-AMT(9)
           MOVE '9'                         TO TB-COMM-KBN(9).
           EXIT.
      *
      *================================================================*
      *  4000-CALC-COMMISSION                                           *
      *  手数料計算処理（COMMST 1レコード処理）                        *
      *================================================================*
       4000-CALC-COMMISSION SECTION.
           ADD 1                            TO WS-CNT-COMMST-IN
      *    --- 約定金額チェック ---
           IF COMMST-EXEC-AMT = ZERO
               MOVE 'E201'                  TO WS-ERR-CODE
               MOVE 'EXEC-AMT IS ZERO'      TO WS-ERR-TEXT
               PERFORM 4900-WRITE-COMERR
               ADD 1                        TO WS-CNT-ERR
               IF WS-CNT-ERR > DC-MAX-ERROR-CNT
                   PERFORM 9100-CLOSE-FILES
                   MOVE 12                  TO WS-RETURN-CODE
                   MOVE WS-RETURN-CODE      TO RETURN-CODE
                   STOP RUN
               END-IF
               READ COMMST
               IF WS-COMMST-STATUS = DC-STATUS-EOF
                   SET COMMST-EOF           TO TRUE
               ELSE
                   IF WS-COMMST-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E012'          TO WS-ERR-CODE
                       MOVE 'COMMST READ ERROR'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   END-IF
               END-IF
               EXIT
           END-IF
      *    --- 手数料率区分決定 ---
           MOVE COMMST-EXEC-AMT             TO WS-EXEC-AMT
           PERFORM 4100-DETERMINE-COMM-RATE
           IF WS-RETURN-CODE NOT = ZERO
               READ COMMST
               IF WS-COMMST-STATUS = DC-STATUS-EOF
                   SET COMMST-EOF           TO TRUE
               ELSE
                   IF WS-COMMST-STATUS NOT = DC-STATUS-NORMAL
                       MOVE 'E012'          TO WS-ERR-CODE
                       MOVE 'COMMST READ ERROR'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
                   END-IF
               END-IF
               MOVE ZERO                    TO WS-RETURN-CODE
               EXIT
           END-IF
      *    --- 手数料計算額算出（約定金額×手数料率÷10000＋固定額） ---
           COMPUTE WS-CALC-WORK-AMT =
               WS-EXEC-AMT * WS-COMM-RATE-WORK / 100
               ON SIZE ERROR
                   MOVE 'E014'              TO WS-ERR-CODE
                   MOVE 'COMM CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
           END-COMPUTE
           COMPUTE WS-COMM-CALC-AMT =
               FUNCTION INTEGER(WS-CALC-WORK-AMT)
                   + WS-COMM-FIXED-WORK
               ON SIZE ERROR
                   MOVE 'E014'              TO WS-ERR-CODE
                   MOVE 'COMM CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
           END-COMPUTE
      *    --- 最低手数料チェック ---
           IF WS-COMM-CALC-AMT < DC-MIN-COMM-AMT
               MOVE DC-MIN-COMM-AMT         TO WS-COMM-AMT
               MOVE DC-MIN-COMM-FLG-ON      TO WS-MIN-COMM-FLG
               ADD 1                        TO WS-CNT-MIN-COMM
           ELSE
               MOVE WS-COMM-CALC-AMT        TO WS-COMM-AMT
               MOVE DC-MIN-COMM-FLG-OFF     TO WS-MIN-COMM-FLG
           END-IF
      *    --- 消費税計算（手数料額×3÷100 円未満切り捨て） ---
           COMPUTE WS-CALC-WORK-AMT2 =
               WS-COMM-AMT * DC-TAX-RATE / 100
               ON SIZE ERROR
                   MOVE 'E015'              TO WS-ERR-CODE
                   MOVE 'TAX CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
           END-COMPUTE
           COMPUTE WS-TAX-AMT =
               FUNCTION INTEGER(WS-CALC-WORK-AMT2)
               ON SIZE ERROR
                   MOVE 'E015'              TO WS-ERR-CODE
                   MOVE 'TAX CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
           END-COMPUTE
      *    --- 手数料消費税合計 ---
           COMPUTE WS-COMM-TAX-AMT =
               WS-COMM-AMT + WS-TAX-AMT
               ON SIZE ERROR
                   MOVE 'E016'              TO WS-ERR-CODE
                   MOVE 'COMM-TAX CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
           END-COMPUTE
      *    --- 受渡金額算出 ---
           IF COMMST-BUY
               COMPUTE WS-DELIV-AMT =
                   WS-EXEC-AMT + WS-COMM-TAX-AMT
                   ON SIZE ERROR
                       MOVE 'E016'          TO WS-ERR-CODE
                       MOVE 'DELIV-AMT CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
               END-COMPUTE
           ELSE
               COMPUTE WS-DELIV-AMT =
                   WS-EXEC-AMT - WS-COMM-TAX-AMT
                   ON SIZE ERROR
                       MOVE 'E016'          TO WS-ERR-CODE
                       MOVE 'DELIV-AMT CALC OVERFLOW'
                                            TO WS-ERR-TEXT
                       PERFORM 9400-FILE-ERROR
               END-COMPUTE
           END-IF
      *    --- COMSWRK出力 ---
           PERFORM 4800-WRITE-COMSWRK
      *    --- 次レコード読込 ---
           READ COMMST
           IF WS-COMMST-STATUS = DC-STATUS-EOF
               SET COMMST-EOF               TO TRUE
           ELSE
               IF WS-COMMST-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E012'              TO WS-ERR-CODE
                   MOVE 'COMMST READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF.
           EXIT.
      *
      *================================================================*
      *  4100-DETERMINE-COMM-RATE                                       *
      *  手数料率区分決定（テーブル検索）                               *
      *================================================================*
       4100-DETERMINE-COMM-RATE SECTION.
           MOVE ZERO                        TO WS-COMM-IDX-WORK
           SET WS-COMM-IDX                  TO 1
           PERFORM VARYING WS-COMM-IDX FROM 1 BY 1
                   UNTIL WS-COMM-IDX > DC-COMM-TBL-MAX
               IF WS-EXEC-AMT <= TB-COMM-LIMIT-AMT(WS-COMM-IDX)
                   MOVE TB-COMM-RATE(WS-COMM-IDX)
                                            TO WS-COMM-RATE-WORK
                   MOVE TB-COMM-FIXED-AMT(WS-COMM-IDX)
                                            TO WS-COMM-FIXED-WORK
                   MOVE TB-COMM-KBN(WS-COMM-IDX)
                                            TO WS-COMM-KBN-WORK
                   MOVE WS-COMM-IDX         TO WS-COMM-IDX-WORK
                   STOP PERFORM
               END-IF
           END-PERFORM
           IF WS-COMM-IDX-WORK = ZERO
               MOVE 'E203'                  TO WS-ERR-CODE
               MOVE 'COMM-RATE KBN NOT FOUND'
                                            TO WS-ERR-TEXT
               PERFORM 4900-WRITE-COMERR
               ADD 1                        TO WS-CNT-ERR
               IF WS-CNT-ERR > DC-MAX-ERROR-CNT
                   PERFORM 9100-CLOSE-FILES
                   MOVE 12                  TO WS-RETURN-CODE
                   MOVE WS-RETURN-CODE      TO RETURN-CODE
                   STOP RUN
               END-IF
               MOVE 8                       TO WS-RETURN-CODE
           END-IF.
           EXIT.
      *
      *================================================================*
      *  4800-WRITE-COMSWRK                                             *
      *  手数料計算ソートワークファイル出力                             *
      *================================================================*
       4800-WRITE-COMSWRK SECTION.
           MOVE COMMST-CUST-CODE            TO COMSWRK-CUST-CODE
           MOVE COMMST-EXEC-NO              TO COMSWRK-EXEC-NO
           MOVE COMMST-STK-CODE             TO COMSWRK-STK-CODE
           MOVE COMMST-EXEC-DATE            TO COMSWRK-EXEC-DATE
           MOVE COMMST-DELIV-DATE           TO COMSWRK-DELIV-DATE
           MOVE COMMST-BAIBAI-KBN           TO COMSWRK-BAIBAI-KBN
           MOVE COMMST-TORIHIKI-KBN         TO COMSWRK-TORIHIKI-KBN
           MOVE WS-EXEC-AMT                 TO COMSWRK-EXEC-AMT
           MOVE WS-COMM-KBN-WORK            TO COMSWRK-COMM-KBN
           MOVE WS-COMM-RATE-WORK           TO COMSWRK-COMM-RATE
           MOVE WS-COMM-CALC-AMT            TO COMSWRK-COMM-CALC-AMT
           MOVE WS-MIN-COMM-FLG             TO COMSWRK-MIN-COMM-FLG
           MOVE WS-COMM-AMT                 TO COMSWRK-COMM-AMT
           MOVE DC-TAX-RATE                 TO COMSWRK-TAX-RATE
           MOVE WS-TAX-AMT                  TO COMSWRK-TAX-AMT
           MOVE WS-COMM-TAX-AMT             TO COMSWRK-COMM-TAX-AMT
           MOVE WS-DELIV-AMT                TO COMSWRK-DELIV-AMT
           MOVE COMMST-ACCT-KBN             TO COMSWRK-ACCT-KBN
           WRITE COMSWRK-RECORD
           IF WS-COMSWRK-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E013'                  TO WS-ERR-CODE
               MOVE 'COMSWRK WRITE ERROR'   TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF.
           EXIT.
      *
      *================================================================*
      *  4900-WRITE-COMERR                                              *
      *  手数料計算エラーファイル出力                                   *
      *================================================================*
       4900-WRITE-COMERR SECTION.
           MOVE WS-PROC-DATE                TO COMERR-PROC-DATE
           MOVE WS-ERR-CODE                 TO COMERR-ERR-CODE
           MOVE COMMST-CUST-CODE            TO COMERR-CUST-CODE
           MOVE COMMST-EXEC-NO              TO COMERR-EXEC-NO
           MOVE WS-ERR-TEXT                 TO COMERR-ERR-TEXT
           WRITE COMERR-RECORD
           IF WS-COMERR-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E013'                  TO WS-ERR-CODE
               MOVE 'COMERR WRITE ERROR'    TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           DISPLAY 'SECB030W ERR=' WS-ERR-CODE
                   ' CUST=' COMMST-CUST-CODE
                   ' EXEC=' COMMST-EXEC-NO
                   UPON CONSOLE.
           EXIT.

      *
      *================================================================*
      *  5000-OUTPUT-RESULT                                             *
      *  手数料計算結果出力（COMSWRK 1レコード処理）                   *
      *================================================================*
       5000-OUTPUT-RESULT SECTION.
      *    --- グループブレーク判定（顧客コード変化） ---
           MOVE COMSWRK-CUST-CODE           TO WS-CURR-CUST-CODE
           IF WS-PREV-CUST-CODE = SPACES
               MOVE WS-CURR-CUST-CODE       TO WS-PREV-CUST-CODE
               PERFORM 5100-INIT-AGG-WORK
           ELSE
               IF WS-CURR-CUST-CODE NOT = WS-PREV-CUST-CODE
                   PERFORM 5200-WRITE-COMAGG
                   MOVE WS-CURR-CUST-CODE   TO WS-PREV-CUST-CODE
                   PERFORM 5100-INIT-AGG-WORK
               END-IF
           END-IF
      *    --- COMREAL出力 ---
           PERFORM 5300-WRITE-COMREAL
      *    --- YAKJIN 手数料計算済みフラグ更新 ---
           PERFORM 5400-UPDATE-YAKJIN
      *    --- 顧客別集計加算 ---
           ADD 1                            TO WS-AGG-EXEC-CNT
           ADD COMSWRK-EXEC-AMT             TO WS-AGG-EXEC-AMT-TOTAL
           ADD COMSWRK-COMM-AMT             TO WS-AGG-COMM-AMT-TOTAL
           ADD COMSWRK-TAX-AMT              TO WS-AGG-TAX-AMT-TOTAL
           ADD COMSWRK-COMM-TAX-AMT         TO WS-AGG-COMM-TAX-TOTAL
           IF COMSWRK-BAIBAI-KBN = '1'
               ADD COMSWRK-DELIV-AMT        TO WS-AGG-BUY-AMT-TOTAL
           ELSE
               ADD COMSWRK-EXEC-AMT         TO WS-AGG-SELL-AMT-TOTAL
           END-IF
      *    --- 次レコード読込 ---
           READ COMSWRK
           IF WS-COMSWRK-STATUS = DC-STATUS-EOF
               SET COMSWRK-EOF              TO TRUE
           ELSE
               IF WS-COMSWRK-STATUS NOT = DC-STATUS-NORMAL
                   MOVE 'E020'              TO WS-ERR-CODE
                   MOVE 'COMSWRK READ ERROR'
                                            TO WS-ERR-TEXT
                   PERFORM 9400-FILE-ERROR
               END-IF
           END-IF.
           EXIT.
      *
      *================================================================*
      *  5100-INIT-AGG-WORK                                             *
      *  顧客別集計作業域初期化                                         *
      *================================================================*
       5100-INIT-AGG-WORK SECTION.
           MOVE ZERO                        TO WS-AGG-EXEC-CNT
           MOVE ZERO                        TO WS-AGG-EXEC-AMT-TOTAL
           MOVE ZERO                        TO WS-AGG-COMM-AMT-TOTAL
           MOVE ZERO                        TO WS-AGG-TAX-AMT-TOTAL
           MOVE ZERO                        TO WS-AGG-COMM-TAX-TOTAL
           MOVE ZERO                        TO WS-AGG-BUY-AMT-TOTAL
           MOVE ZERO                        TO WS-AGG-SELL-AMT-TOTAL.
           EXIT.
      *
      *================================================================*
      *  5200-WRITE-COMAGG                                              *
      *  手数料集計ファイル出力（顧客ブレーク時）                       *
      *================================================================*
       5200-WRITE-COMAGG SECTION.
           MOVE WS-PREV-CUST-CODE           TO COMAGG-CUST-CODE
           MOVE WS-PROC-DATE                TO COMAGG-PROC-DATE
           MOVE WS-AGG-EXEC-CNT             TO COMAGG-EXEC-CNT
           MOVE WS-AGG-EXEC-AMT-TOTAL       TO COMAGG-EXEC-AMT-TOTAL
           MOVE WS-AGG-COMM-AMT-TOTAL       TO COMAGG-COMM-AMT-TOTAL
           MOVE WS-AGG-TAX-AMT-TOTAL        TO COMAGG-TAX-AMT-TOTAL
           MOVE WS-AGG-COMM-TAX-TOTAL       TO COMAGG-COMM-TAX-TOTAL
           MOVE WS-AGG-BUY-AMT-TOTAL        TO COMAGG-BUY-AMT-TOTAL
           MOVE WS-AGG-SELL-AMT-TOTAL       TO COMAGG-SELL-AMT-TOTAL
           WRITE COMAGG-RECORD
           IF WS-COMAGG-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E021'                  TO WS-ERR-CODE
               MOVE 'COMAGG WRITE ERROR'    TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1                            TO WS-CNT-COMAGG-OUT.
           EXIT.
      *
      *================================================================*
      *  5300-WRITE-COMREAL                                             *
      *  手数料計算結果ファイル出力                                     *
      *================================================================*
       5300-WRITE-COMREAL SECTION.
           MOVE COMSWRK-CUST-CODE           TO COMREAL-CUST-CODE
           MOVE COMSWRK-EXEC-NO             TO COMREAL-EXEC-NO
           MOVE COMSWRK-STK-CODE            TO COMREAL-STK-CODE
           MOVE COMSWRK-EXEC-DATE           TO COMREAL-EXEC-DATE
           MOVE COMSWRK-DELIV-DATE          TO COMREAL-DELIV-DATE
           MOVE COMSWRK-BAIBAI-KBN          TO COMREAL-BAIBAI-KBN
           MOVE COMSWRK-TORIHIKI-KBN        TO COMREAL-TORIHIKI-KBN
           MOVE COMSWRK-EXEC-AMT            TO COMREAL-EXEC-AMT
           MOVE COMSWRK-COMM-KBN            TO COMREAL-COMM-KBN
           MOVE COMSWRK-COMM-RATE           TO COMREAL-COMM-RATE
           MOVE COMSWRK-COMM-CALC-AMT       TO COMREAL-COMM-CALC-AMT
           MOVE COMSWRK-MIN-COMM-FLG        TO COMREAL-MIN-COMM-FLG
           MOVE COMSWRK-COMM-AMT            TO COMREAL-COMM-AMT
           MOVE COMSWRK-TAX-RATE            TO COMREAL-TAX-RATE
           MOVE COMSWRK-TAX-AMT             TO COMREAL-TAX-AMT
           MOVE COMSWRK-COMM-TAX-AMT        TO COMREAL-COMM-TAX-AMT
           MOVE COMSWRK-DELIV-AMT           TO COMREAL-DELIV-AMT
           MOVE COMSWRK-ACCT-KBN            TO COMREAL-ACCT-KBN
           MOVE WS-PROC-DATE                TO COMREAL-PROC-DATE
           MOVE DC-PGMID                    TO COMREAL-UPD-PGMID
           WRITE COMREAL-RECORD
           IF WS-COMREAL-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E022'                  TO WS-ERR-CODE
               MOVE 'COMREAL WRITE ERROR'   TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1                            TO WS-CNT-COMREAL-OUT.
           EXIT.
      *
      *================================================================*
      *  5400-UPDATE-YAKJIN                                             *
      *  約定情報ファイル 手数料計算済みフラグ更新                      *
      *================================================================*
       5400-UPDATE-YAKJIN SECTION.
           MOVE COMSWRK-CUST-CODE           TO YAKJIN-CUST-CODE
           MOVE COMSWRK-EXEC-NO             TO YAKJIN-EXEC-NO
           READ YAKJIN
           IF WS-YAKJIN-STATUS = DC-STATUS-NOT-FOUND
               MOVE 'E301'                  TO WS-ERR-CODE
               MOVE 'YAKJIN NOT FOUND'      TO WS-ERR-TEXT
               MOVE SQLCODE                 TO WS-SQLCODE-DISP
               PERFORM 9300-DB-ERROR
           END-IF
           IF WS-YAKJIN-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E023'                  TO WS-ERR-CODE
               MOVE 'YAKJIN READ ERROR'     TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE '1'                         TO YAKJIN-COMM-CALC-FLG
           REWRITE YAKJIN-RECORD
           IF WS-YAKJIN-STATUS NOT = DC-STATUS-NORMAL
               MOVE 'E024'                  TO WS-ERR-CODE
               MOVE 'YAKJIN REWRITE ERROR'  TO WS-ERR-TEXT
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1                            TO WS-CNT-YAKJIN-UPD.
           EXIT.
      *
      *================================================================*
      *  9000-WRITE-RESULT-LOG                                          *
      *  処理結果ログ出力                                               *
      *================================================================*
       9000-WRITE-RESULT-LOG SECTION.
           ACCEPT WS-LOG-END-TIME           FROM TIME
           MOVE SPACES                      TO WS-LOG-LINE
           STRING '*** SECB030 処理結果 ***'
                  DELIMITED SIZE            INTO WS-LOG-LINE
           WRITE NBAT030L-RECORD            FROM WS-LOG-LINE
           MOVE SPACES                      TO WS-LOG-LINE
           STRING '処理日付='               DELIMITED SIZE
                  WS-PROC-DATE              DELIMITED SIZE
                  ' 開始='                  DELIMITED SIZE
                  WS-LOG-START-TIME         DELIMITED SIZE
                  ' 終了='                  DELIMITED SIZE
                  WS-LOG-END-TIME           DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT030L-RECORD            FROM WS-LOG-LINE
           MOVE SPACES                      TO WS-LOG-LINE
           MOVE WS-CNT-COMMST-IN            TO WS-LOG-COMMST-IN
           MOVE WS-CNT-COMREAL-OUT          TO WS-LOG-COMREAL-OUT
           STRING '約定入力='               DELIMITED SIZE
                  WS-LOG-COMMST-IN          DELIMITED SIZE
                  ' 結果出力='              DELIMITED SIZE
                  WS-LOG-COMREAL-OUT        DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT030L-RECORD            FROM WS-LOG-LINE
           MOVE SPACES                      TO WS-LOG-LINE
           MOVE WS-CNT-COMAGG-OUT           TO WS-LOG-COMAGG-OUT
           MOVE WS-CNT-YAKJIN-UPD           TO WS-LOG-YAKJIN-UPD
           MOVE WS-CNT-MIN-COMM             TO WS-LOG-MIN-COMM
           STRING '集計出力='               DELIMITED SIZE
                  WS-LOG-COMAGG-OUT         DELIMITED SIZE
                  ' 約定更新='              DELIMITED SIZE
                  WS-LOG-YAKJIN-UPD         DELIMITED SIZE
                  ' 最低手数料='            DELIMITED SIZE
                  WS-LOG-MIN-COMM           DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT030L-RECORD            FROM WS-LOG-LINE
           MOVE SPACES                      TO WS-LOG-LINE
           MOVE WS-CNT-ERR                  TO WS-LOG-ERR-CNT
           STRING 'エラー='                 DELIMITED SIZE
                  WS-LOG-ERR-CNT            DELIMITED SIZE
                  INTO WS-LOG-LINE
           WRITE NBAT030L-RECORD            FROM WS-LOG-LINE.
           EXIT.
      *
      *================================================================*
      *  9100-CLOSE-FILES                                               *
      *  全ファイルクローズ                                             *
      *================================================================*
       9100-CLOSE-FILES SECTION.
           CLOSE COMMST
                 YAKJIN
                 COMREAL
                 COMAGG
                 COMERR
                 NBAT030L
                 COMSWRK.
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
                   DISPLAY 'SECB030I NBAT030 NORMAL END. DATE='
                           WS-PROC-DATE ' RC=0000'
                           UPON CONSOLE
               WHEN 8
                   DISPLAY 'SECB030E NBAT030 ERROR END. DATE='
                           WS-PROC-DATE ' RC=0008'
                           UPON CONSOLE
               WHEN OTHER
                   DISPLAY 'SECB030A NBAT030 ABEND. DATE='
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
           DISPLAY 'SECB030E DB2 ERROR SQLCODE='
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
           DISPLAY 'SECB030E FILE ERROR ERRCODE='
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
           DISPLAY 'SECB030A ABEND ' WS-ERR-CODE
                   UPON CONSOLE
           PERFORM 9100-CLOSE-FILES
           MOVE 16                          TO WS-RETURN-CODE
           MOVE WS-RETURN-CODE              TO RETURN-CODE
           STOP RUN.
           EXIT.
