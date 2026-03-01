      *================================================================*
      *  PROGRAM-ID: SECB050                                          *
      *  PROGRAM-NAME: 帳票出力処理                                  *
      *  SYSTEM: 証券基幹システム 夜間バッチサブシステム               *
      *  FUNCTION: NBAT040（税務計算処理）正常終了時に起動、          *
      *            顧客向け各種帳票データを生成し、帳票出力データ      *
      *            ファイル（RPTDATA）へ統合出力する。                *
      *            RPT-001（取引報告書）毎営業日                      *
      *            RPT-002（残高報告書）毎営業日                      *
      *            RPT-003（損益計算書）毎営業日                      *
      *            RPT-004（月次取引明細書）月末のみ                  *
      *            RPT-005（年間取引報告書）年度末のみ                *
      *  AUTHOR: 田中 一郎 システム開発部 第一開発課                  *
      *  DATE-WRITTEN: 1993-04-01                                      *
      *  REMARKS:                                                       *
      *    入力: YAKJIN CUSTBAL PLREAL PLEVAL COMREAL TAXREAL           *
      *          PLCUM WITHCUMY CUSTMST STKMST NBATPRM                 *
      *    出力: RPTDATA RPTERR NBAT050L                               *
      *    ワーク: RPT001WRK RPT002WRK RPT003WRK                       *
      *            RPT004WRK RPT005WRK                                 *
      *----------------------------------------------------------------*
      *  変更履歴:                                                      *
      *  1993-04-15 田中一郎 RV-001-001 フィールド名二重プレフィックス修正  *
      *             RV-001-004/RV-002-001 ABEND時RC=16に修正           *
      *             RV-001-005/006 SEARCH ALL（二分探索）に変更        *
      *             RV-001-007 COMPUTE→MOVE変更                       *
      *             RV-001-008 JCLコメント修正                         *
      *             RV-002-002 エラー件数によるRC分岐実装              *
      *             RV-002-003 マスタ未登録時警告処理実装              *
      *             RV-002-004 CUSTBAL SEQUENTIAL定義に修正            *
      *             RV-002-010 保有数量ゼロスキップ処理追加            *
      *             RV-002-011 受渡日・約定状態フィルタリング追加      *
      *  2026-03-01 Bob RV-002-001 PLEVAL/TAXREALマッチング処理実装    *
      *             RV-002-006 COMREALマッチング処理実装               *
      *             RV-003-001 最終顧客の6400/6500呼び出し追加         *
      *             RV-003-002 COMREALマッチング後の先読み処理修正     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID.    SECB050.
       AUTHOR.        TANAKA ICHIRO.
       DATE-WRITTEN.  1993-04-01.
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
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-CUSTBAL-STATUS.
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
           SELECT COMREAL
               ASSIGN TO COMREAL
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-COMREAL-STATUS.
           SELECT TAXREAL
               ASSIGN TO TAXREAL
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-TAXREAL-STATUS.
           SELECT PLCUM
               ASSIGN TO PLCUM
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS SEQUENTIAL
               RECORD KEY   IS PLCUM-CUST-CODE
               FILE STATUS  IS WS-PLCUM-STATUS.
           SELECT WITHCUMY
               ASSIGN TO WITHCUMY
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS SEQUENTIAL
               RECORD KEY   IS WITHCUMY-CUST-CODE
               FILE STATUS  IS WS-WITHCUMY-STATUS.
           SELECT CUSTMST
               ASSIGN TO CUSTMST
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS SEQUENTIAL
               RECORD KEY   IS CUSTMST-CUST-CODE
               FILE STATUS  IS WS-CUSTMST-STATUS.
           SELECT STKMST
               ASSIGN TO STKMST
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS SEQUENTIAL
               RECORD KEY   IS STKMST-STK-CODE
               FILE STATUS  IS WS-STKMST-STATUS.
           SELECT NBATPRM
               ASSIGN TO NBATPRM
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-NBATPRM-STATUS.
      *    --- 出力ファイル ---
           SELECT RPTDATA
               ASSIGN TO RPTDATA
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-RPTDATA-STATUS.
           SELECT RPTERR
               ASSIGN TO RPTERR
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-RPTERR-STATUS.
           SELECT NBAT050L
               ASSIGN TO NBAT050L
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-NBAT050L-STATUS.
      *    --- ワークファイル ---
           SELECT RPT001WRK
               ASSIGN TO RPT001WRK
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-RPT001WRK-STATUS.
           SELECT RPT002WRK
               ASSIGN TO RPT002WRK
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-RPT002WRK-STATUS.
           SELECT RPT003WRK
               ASSIGN TO RPT003WRK
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-RPT003WRK-STATUS.
           SELECT RPT004WRK
               ASSIGN TO RPT004WRK
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-RPT004WRK-STATUS.
           SELECT RPT005WRK
               ASSIGN TO RPT005WRK
               ORGANIZATION IS SEQUENTIAL
               ACCESS MODE  IS SEQUENTIAL
               FILE STATUS  IS WS-RPT005WRK-STATUS.
      *
       DATA DIVISION.
       FILE SECTION.
      *----------------------------------------------------------------*
      *  YAKJIN - 紁E�E��E�ファイル�E�E�E��E�E力！E                                *
      *----------------------------------------------------------------*
       FD  YAKJIN
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  YAKJIN-RECORD.
           05  YAKJIN-CUST-CODE        PIC X(7).
           05  YAKJIN-EXEC-NO          PIC X(10).
           05  YAKJIN-STK-CODE         PIC X(6).
           05  YAKJIN-EXEC-DATE        PIC X(8).
           05  YAKJIN-DELIVERY-DATE    PIC X(8).
           05  YAKJIN-SELL-BUY-KBN     PIC X(1).
               88  YAKJIN-BUY          VALUE '1'.
               88  YAKJIN-SELL         VALUE '2'.
           05  YAKJIN-EXEC-QTY         PIC S9(9) COMP-3.
           05  YAKJIN-EXEC-PRICE       PIC S9(9) COMP-3.
           05  YAKJIN-EXEC-AMT         PIC S9(15) COMP-3.
           05  YAKJIN-STATUS           PIC X(1).
               88  YAKJIN-CONFIRMED    VALUE '1'.
           05  YAKJIN-FILLER           PIC X(55).
      *----------------------------------------------------------------*
      *  CUSTBAL - 顧客有価証券残高ファイル�E�E�E��E�E力！E                   *
      *----------------------------------------------------------------*
       FD  CUSTBAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  CUSTBAL-RECORD.
           05  CUSTBAL-CUST-CODE       PIC X(7).
           05  CUSTBAL-STK-CODE        PIC X(6).
           05  CUSTBAL-HOLD-QTY        PIC S9(9) COMP-3.
           05  CUSTBAL-ACQ-PRICE       PIC S9(9) COMP-3.
           05  CUSTBAL-ACQ-AMT         PIC S9(15) COMP-3.
           05  CUSTBAL-EVAL-PRICE      PIC S9(9) COMP-3.
           05  CUSTBAL-EVAL-AMT        PIC S9(15) COMP-3.
           05  CUSTBAL-EVAL-PL         PIC S9(15) COMP-3.
           05  CUSTBAL-FILLER          PIC X(20).
      *----------------------------------------------------------------*
      *  PLREAL - 実現損益計算結果ファイル�E�E�E��E�E力！E                    *
      *----------------------------------------------------------------*
       FD  PLREAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  PLREAL-RECORD.
           05  PLREAL-CUST-CODE        PIC X(7).
           05  PLREAL-EXEC-NO          PIC X(10).
           05  PLREAL-STK-CODE         PIC X(6).
           05  PLREAL-EXEC-DATE        PIC X(8).
           05  PLREAL-SELL-QTY         PIC S9(9) COMP-3.
           05  PLREAL-SELL-PRICE       PIC S9(9) COMP-3.
           05  PLREAL-SELL-AMT         PIC S9(15) COMP-3.
           05  PLREAL-ACQ-PRICE        PIC S9(9) COMP-3.
           05  PLREAL-ACQ-AMT          PIC S9(15) COMP-3.
           05  PLREAL-PL-AMT           PIC S9(15) COMP-3.
           05  PLREAL-PL-KBN           PIC X(1).
               88  PLREAL-GAIN         VALUE '1'.
               88  PLREAL-LOSS         VALUE '2'.
           05  PLREAL-FILLER           PIC X(129).
      *----------------------------------------------------------------*
      *  PLEVAL - 評価損益計算結果ファイル�E�E�E��E�E力！E                    *
      *----------------------------------------------------------------*
       FD  PLEVAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  PLEVAL-RECORD.
           05  PLEVAL-CUST-CODE        PIC X(7).
           05  PLEVAL-STK-CODE         PIC X(6).
           05  PLEVAL-HOLD-QTY         PIC S9(9) COMP-3.
           05  PLEVAL-EVAL-PRICE       PIC S9(9) COMP-3.
           05  PLEVAL-ACQ-PRICE        PIC S9(9) COMP-3.
           05  PLEVAL-EVAL-AMT         PIC S9(15) COMP-3.
           05  PLEVAL-EVAL-PL          PIC S9(15) COMP-3.
           05  PLEVAL-FILLER           PIC X(149).
      *----------------------------------------------------------------*
      *  COMREAL - 手数料計算結果ファイル�E�E�E��E�E力！E                     *
      *----------------------------------------------------------------*
       FD  COMREAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  COMREAL-RECORD.
           05  COMREAL-CUST-CODE       PIC X(7).
           05  COMREAL-EXEC-NO         PIC X(10).
           05  COMREAL-STK-CODE        PIC X(6).
           05  COMREAL-SELL-BUY-KBN    PIC X(1).
           05  COMREAL-EXEC-AMT        PIC S9(15) COMP-3.
           05  COMREAL-COMM-AMT        PIC S9(9) COMP-3.
           05  COMREAL-TAX-AMT         PIC S9(9) COMP-3.
           05  COMREAL-COMM-TOTAL      PIC S9(9) COMP-3.
           05  COMREAL-DELIVERY-AMT    PIC S9(15) COMP-3.
           05  COMREAL-DELIVERY-DATE   PIC X(8).
           05  COMREAL-FILLER          PIC X(83).
      *----------------------------------------------------------------*
      *  TAXREAL - 税務計算結果ファイル�E�E�E��E�E力！E                       *
      *----------------------------------------------------------------*
       FD  TAXREAL
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  TAXREAL-RECORD.
           05  TAXREAL-PROC-DATE       PIC X(8).
           05  TAXREAL-CUST-CODE       PIC X(7).
           05  TAXREAL-SELL-CNT        PIC S9(5) COMP-3.
           05  TAXREAL-SELL-AMT        PIC S9(15) COMP-3.
           05  TAXREAL-PL-AMT          PIC S9(15) COMP-3.
           05  TAXREAL-WITHHOLDING-TAX PIC S9(11) COMP-3.
           05  TAXREAL-ACTUAL-TAX      PIC S9(11) COMP-3.
           05  TAXREAL-OVER-UNDER-TAX  PIC S9(11) COMP-3.
           05  TAXREAL-ACCT-TYPE       PIC X(1).
           05  TAXREAL-FILLER          PIC X(43).
      *----------------------------------------------------------------*
      *  PLCUM - 月次実現損益累計ファイル�E�E�E��E�E力！E                     *
      *----------------------------------------------------------------*
       FD  PLCUM
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  PLCUM-RECORD.
           05  PLCUM-CUST-CODE         PIC X(7).
           05  PLCUM-PROC-MONTH        PIC X(6).
           05  PLCUM-SELL-AMT          PIC S9(15) COMP-3.
           05  PLCUM-PL-AMT            PIC S9(15) COMP-3.
           05  PLCUM-COMM-AMT          PIC S9(9) COMP-3.
           05  PLCUM-TAX-AMT           PIC S9(9) COMP-3.
           05  PLCUM-FILLER            PIC X(30).
      *----------------------------------------------------------------*
      *  WITHCUMY - 年次源泉徴収累計ファイル�E�E�E��E�E力！E                  *
      *----------------------------------------------------------------*
       FD  WITHCUMY
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  WITHCUMY-RECORD.
           05  WITHCUMY-CUST-CODE      PIC X(7).
           05  WITHCUMY-YEAR-SELL-AMT  PIC S9(15) COMP-3.
           05  WITHCUMY-YEAR-WITH-TAX  PIC S9(11) COMP-3.
           05  WITHCUMY-YEAR-ACTUAL-TAX PIC S9(11) COMP-3.
           05  WITHCUMY-FIRST-DATE     PIC X(8).
           05  WITHCUMY-LAST-UPD-DATE  PIC X(8).
           05  WITHCUMY-FILLER         PIC X(20).
      *----------------------------------------------------------------*
      *  CUSTMST - 顧客マスタファイル�E�E�E��E�E力！E                         *
      *----------------------------------------------------------------*
       FD  CUSTMST
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  CUSTMST-RECORD.
           05  CUSTMST-CUST-CODE       PIC X(7).
           05  CUSTMST-CUST-NAME       PIC X(20).
           05  CUSTMST-CUST-KANA       PIC X(20).
           05  CUSTMST-ADDRESS1        PIC X(30).
           05  CUSTMST-ADDRESS2        PIC X(30).
           05  CUSTMST-ACCT-TYPE       PIC X(1).
               88  CUSTMST-GENERAL     VALUE '1'.
               88  CUSTMST-WITHHOLDING VALUE '2'.
           05  CUSTMST-FILLER          PIC X(12).
      *----------------------------------------------------------------*
      *  STKMST - 銘柄マスタファイル�E�E�E��E�E力！E                          *
      *----------------------------------------------------------------*
       FD  STKMST
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  STKMST-RECORD.
           05  STKMST-STK-CODE         PIC X(6).
           05  STKMST-STK-NAME         PIC X(20).
           05  STKMST-MARKET-KBN       PIC X(1).
           05  STKMST-TRADE-UNIT       PIC S9(5) COMP-3.
           05  STKMST-FILLER           PIC X(20).
      *----------------------------------------------------------------*
      *  NBATPRM - バッチE��E琁E�E��E�ラメータファイル�E�E�E��E�E力！E               *
      *----------------------------------------------------------------*
       FD  NBATPRM
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  NBATPRM-RECORD.
           05  NBATPRM-PROC-DATE           PIC X(8).
           05  NBATPRM-MONTHEND-FLG    PIC X(1).
           05  NBATPRM-YEAREND-FLG     PIC X(1).
           05  NBATPRM-RPT001-FLG      PIC X(1).
           05  NBATPRM-RPT002-FLG      PIC X(1).
           05  NBATPRM-RPT003-FLG      PIC X(1).
           05  NBATPRM-FILLER          PIC X(67).
      *----------------------------------------------------------------*
      *  RPTDATA - 帳票出力データファイル�E�E�E��E�E力！E                     *
      *----------------------------------------------------------------*
       FD  RPTDATA
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  RPTDATA-RECORD.
           05  RPTDATA-REC-TYPE        PIC X(2).
           05  RPTDATA-RPT-ID          PIC X(7).
           05  RPTDATA-CUST-CODE       PIC X(7).
           05  RPTDATA-PAGE-NO         PIC 9(4).
           05  RPTDATA-LINE-NO         PIC 9(2).
           05  RPTDATA-PRINT-DATA      PIC X(110).
      *----------------------------------------------------------------*
      *  RPTERR - 帳票出力エラーファイル�E�E�E��E�E力！E                      *
      *----------------------------------------------------------------*
       FD  RPTERR
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  RPTERR-RECORD               PIC X(120).
      *----------------------------------------------------------------*
      *  NBAT050L - 処琁E�E��E�果ログファイル�E�E�E��E�E力！E                      *
      *----------------------------------------------------------------*
       FD  NBAT050L
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  NBAT050L-RECORD             PIC X(133).
      *----------------------------------------------------------------*
      *  RPT001WRK - 取引報告書ワークファイル                          *
      *----------------------------------------------------------------*
       FD  RPT001WRK
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  RPT001WRK-RECORD.
           05  RPT001WRK-REC-TYPE      PIC X(2).
           05  RPT001WRK-RPT-ID        PIC X(7).
           05  RPT001WRK-CUST-CODE     PIC X(7).
           05  RPT001WRK-PAGE-NO       PIC 9(4).
           05  RPT001WRK-LINE-NO       PIC 9(2).
           05  RPT001WRK-PRINT-DATA    PIC X(110).
      *----------------------------------------------------------------*
      *  RPT002WRK - 残高報告書ワークファイル                          *
      *----------------------------------------------------------------*
       FD  RPT002WRK
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  RPT002WRK-RECORD.
           05  RPT002WRK-REC-TYPE      PIC X(2).
           05  RPT002WRK-RPT-ID        PIC X(7).
           05  RPT002WRK-CUST-CODE     PIC X(7).
           05  RPT002WRK-PAGE-NO       PIC 9(4).
           05  RPT002WRK-LINE-NO       PIC 9(2).
           05  RPT002WRK-PRINT-DATA    PIC X(110).
      *----------------------------------------------------------------*
      *  RPT003WRK - 損益計算書ワークファイル                          *
      *----------------------------------------------------------------*
       FD  RPT003WRK
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  RPT003WRK-RECORD.
           05  RPT003WRK-REC-TYPE      PIC X(2).
           05  RPT003WRK-RPT-ID        PIC X(7).
           05  RPT003WRK-CUST-CODE     PIC X(7).
           05  RPT003WRK-PAGE-NO       PIC 9(4).
           05  RPT003WRK-LINE-NO       PIC 9(2).
           05  RPT003WRK-PRINT-DATA    PIC X(110).
      *----------------------------------------------------------------*
      *  RPT004WRK - 月次取引�E細書ワークファイル                      *
      *----------------------------------------------------------------*
       FD  RPT004WRK
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  RPT004WRK-RECORD.
           05  RPT004WRK-REC-TYPE      PIC X(2).
           05  RPT004WRK-RPT-ID        PIC X(7).
           05  RPT004WRK-CUST-CODE     PIC X(7).
           05  RPT004WRK-PAGE-NO       PIC 9(4).
           05  RPT004WRK-LINE-NO       PIC 9(2).
           05  RPT004WRK-PRINT-DATA    PIC X(110).
      *----------------------------------------------------------------*
      *  RPT005WRK - 年間取引報告書ワークファイル                      *
      *----------------------------------------------------------------*
       FD  RPT005WRK
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           LABEL RECORDS ARE STANDARD.
       01  RPT005WRK-RECORD.
           05  RPT005WRK-REC-TYPE      PIC X(2).
           05  RPT005WRK-RPT-ID        PIC X(7).
           05  RPT005WRK-CUST-CODE     PIC X(7).
           05  RPT005WRK-PAGE-NO       PIC 9(4).
           05  RPT005WRK-LINE-NO       PIC 9(2).
           05  RPT005WRK-PRINT-DATA    PIC X(110).
      *
       WORKING-STORAGE SECTION.
      *================================================================*
      *  定数定義                                                       *
      *================================================================*
       01  WS-CONSTANTS.
           05  DC-STATUS-NORMAL        PIC XX      VALUE '00'.
           05  DC-STATUS-EOF           PIC XX      VALUE '10'.
           05  DC-STATUS-NOT-FOUND     PIC XX      VALUE '23'.
           05  DC-MAX-CUST-CNT         PIC S9(7) COMP-3
                                                   VALUE 1000000.
           05  DC-MAX-STK-CNT          PIC S9(5) COMP-3
                                                   VALUE 5000.
           05  DC-MAX-ERROR-CNT        PIC S9(5) COMP-3
                                                   VALUE 100.
           05  DC-MAX-LINE-PER-PAGE    PIC S9(2) COMP-3
                                                   VALUE 60.
           05  DC-RPT001-ID            PIC X(7)    VALUE 'RPT-001'.
           05  DC-RPT002-ID            PIC X(7)    VALUE 'RPT-002'.
           05  DC-RPT003-ID            PIC X(7)    VALUE 'RPT-003'.
           05  DC-RPT004-ID            PIC X(7)    VALUE 'RPT-004'.
           05  DC-RPT005-ID            PIC X(7)    VALUE 'RPT-005'.
           05  DC-REC-TYPE-HDR         PIC XX      VALUE 'HD'.
           05  DC-REC-TYPE-DTL         PIC XX      VALUE 'DT'.
           05  DC-REC-TYPE-FTR         PIC XX      VALUE 'FT'.
           05  DC-REC-TYPE-PAGE        PIC XX      VALUE 'PG'.
           05  DC-ACCT-TYPE-GENERAL    PIC X(1)    VALUE '1'.
           05  DC-ACCT-TYPE-WITH       PIC X(1)    VALUE '2'.
           05  DC-FLG-ON               PIC X(1)    VALUE '1'.
           05  DC-FLG-OFF              PIC X(1)    VALUE '0'.
      *================================================================*
      *  ファイルスチE�E�Eタス変数                                         *
      *================================================================*
       01  WS-FILE-STATUS.
           05  WS-YAKJIN-STATUS        PIC XX.
           05  WS-CUSTBAL-STATUS       PIC XX.
           05  WS-PLREAL-STATUS        PIC XX.
           05  WS-PLEVAL-STATUS        PIC XX.
           05  WS-COMREAL-STATUS       PIC XX.
           05  WS-TAXREAL-STATUS       PIC XX.
           05  WS-PLCUM-STATUS         PIC XX.
           05  WS-WITHCUMY-STATUS      PIC XX.
           05  WS-CUSTMST-STATUS       PIC XX.
           05  WS-STKMST-STATUS        PIC XX.
           05  WS-NBATPRM-STATUS       PIC XX.
           05  WS-RPTDATA-STATUS       PIC XX.
           05  WS-RPTERR-STATUS        PIC XX.
           05  WS-NBAT050L-STATUS      PIC XX.
           05  WS-RPT001WRK-STATUS     PIC XX.
           05  WS-RPT002WRK-STATUS     PIC XX.
           05  WS-RPT003WRK-STATUS     PIC XX.
           05  WS-RPT004WRK-STATUS     PIC XX.
           05  WS-RPT005WRK-STATUS     PIC XX.
      *================================================================*
      *  EOFフラグ                                                      *
      *================================================================*
       01  WS-EOF-FLAGS.
           05  WS-YAKJIN-EOF           PIC X(1)    VALUE '0'.
               88  YAKJIN-EOF          VALUE '1'.
               88  YAKJIN-NOT-EOF      VALUE '0'.
           05  WS-CUSTBAL-EOF          PIC X(1)    VALUE '0'.
               88  CUSTBAL-EOF         VALUE '1'.
               88  CUSTBAL-NOT-EOF     VALUE '0'.
           05  WS-PLREAL-EOF           PIC X(1)    VALUE '0'.
               88  PLREAL-EOF          VALUE '1'.
               88  PLREAL-NOT-EOF      VALUE '0'.
           05  WS-PLEVAL-EOF           PIC X(1)    VALUE '0'.
               88  PLEVAL-EOF          VALUE '1'.
               88  PLEVAL-NOT-EOF      VALUE '0'.
           05  WS-COMREAL-EOF          PIC X(1)    VALUE '0'.
               88  COMREAL-EOF         VALUE '1'.
               88  COMREAL-NOT-EOF     VALUE '0'.
           05  WS-TAXREAL-EOF          PIC X(1)    VALUE '0'.
               88  TAXREAL-EOF         VALUE '1'.
               88  TAXREAL-NOT-EOF     VALUE '0'.
           05  WS-PLCUM-EOF            PIC X(1)    VALUE '0'.
               88  PLCUM-EOF           VALUE '1'.
               88  PLCUM-NOT-EOF       VALUE '0'.
           05  WS-WITHCUMY-EOF         PIC X(1)    VALUE '0'.
               88  WITHCUMY-EOF        VALUE '1'.
               88  WITHCUMY-NOT-EOF    VALUE '0'.
           05  WS-RPT001WRK-EOF        PIC X(1)    VALUE '0'.
               88  RPT001WRK-EOF       VALUE '1'.
               88  RPT001WRK-NOT-EOF   VALUE '0'.
           05  WS-RPT002WRK-EOF        PIC X(1)    VALUE '0'.
               88  RPT002WRK-EOF       VALUE '1'.
               88  RPT002WRK-NOT-EOF   VALUE '0'.
           05  WS-RPT003WRK-EOF        PIC X(1)    VALUE '0'.
               88  RPT003WRK-EOF       VALUE '1'.
               88  RPT003WRK-NOT-EOF   VALUE '0'.
           05  WS-RPT004WRK-EOF        PIC X(1)    VALUE '0'.
               88  RPT004WRK-EOF       VALUE '1'.
               88  RPT004WRK-NOT-EOF   VALUE '0'.
           05  WS-RPT005WRK-EOF        PIC X(1)    VALUE '0'.
               88  RPT005WRK-EOF       VALUE '1'.
               88  RPT005WRK-NOT-EOF   VALUE '0'.
           05  WS-CUSTMST-EOF          PIC X(1)    VALUE '0'.
               88  CUSTMST-EOF         VALUE '1'.
               88  CUSTMST-NOT-EOF     VALUE '0'.
           05  WS-STKMST-EOF           PIC X(1)    VALUE '0'.
               88  STKMST-EOF          VALUE '1'.
               88  STKMST-NOT-EOF      VALUE '0'.
      *================================================================*
      *  処琁E�E��E�御変数                                                   *
      *================================================================*
       01  WS-CONTROL.
           05  WS-PROC-DATE            PIC X(8).
           05  WS-PROC-YEAR            PIC X(4).
           05  WS-PROC-MONTH           PIC X(2).
           05  WS-PROC-DAY             PIC X(2).
           05  WS-MONTH-END            PIC X(1).
               88  WS-IS-MONTH-END     VALUE '1'.
           05  WS-YEAR-END             PIC X(1).
               88  WS-IS-YEAR-END      VALUE '1'.
           05  WS-RPT001-FLG           PIC X(1).
               88  WS-RPT001-ON        VALUE '1'.
           05  WS-RPT002-FLG           PIC X(1).
               88  WS-RPT002-ON        VALUE '1'.
           05  WS-RPT003-FLG           PIC X(1).
               88  WS-RPT003-ON        VALUE '1'.
           05  WS-RETURN-CODE          PIC S9(4) COMP.
           05  WS-ERR-CODE             PIC X(4).
           05  WS-ERR-TEXT             PIC X(40).
      *================================================================*
      *  カウンタ・雁E�E��E�変数                                             *
      *================================================================*
       01  WS-COUNTERS.
           05  WS-CNT-RPT001           PIC S9(9) COMP-3 VALUE ZERO.
           05  WS-CNT-RPT002           PIC S9(9) COMP-3 VALUE ZERO.
           05  WS-CNT-RPT003           PIC S9(9) COMP-3 VALUE ZERO.
           05  WS-CNT-RPT004           PIC S9(9) COMP-3 VALUE ZERO.
           05  WS-CNT-RPT005           PIC S9(9) COMP-3 VALUE ZERO.
           05  WS-CNT-ERR              PIC S9(9) COMP-3 VALUE ZERO.
           05  WS-CNT-WARN             PIC S9(9) COMP-3 VALUE ZERO.
           05  WS-CNT-RPTDATA          PIC S9(9) COMP-3 VALUE ZERO.
      *================================================================*
      *  帳票制御変数                                                   *
      *================================================================*
       01  WS-RPT-CONTROL.
           05  WS-PAGE-NO              PIC S9(4) COMP-3 VALUE ZERO.
           05  WS-LINE-NO              PIC S9(2) COMP-3 VALUE ZERO.
           05  WS-PREV-CUST-CODE       PIC X(7)         VALUE SPACES.
           05  WS-CURR-CUST-CODE       PIC X(7)         VALUE SPACES.
           05  WS-CURR-RPT-ID          PIC X(7)         VALUE SPACES.
      *================================================================*
      *  帳票出力レコード作業埁E                                        *
      *================================================================*
       01  WS-RPT-RECORD.
           05  WS-RPT-REC-TYPE         PIC X(2).
           05  WS-RPT-RPT-ID           PIC X(7).
           05  WS-RPT-CUST-CODE        PIC X(7).
           05  WS-RPT-PAGE-NO          PIC 9(4).
           05  WS-RPT-LINE-NO          PIC 9(2).
           05  WS-RPT-PRINT-DATA       PIC X(110).
      *================================================================*
      *  印刷行作業埁E                                                  *
      *================================================================*
       01  WS-PRINT-LINE               PIC X(110).
      *================================================================*
      *  数値編雁E�E��E�業埁E                                                *
      *================================================================*
       01  WS-EDIT-WORK.
           05  WS-EDIT-AMT15           PIC Z(12)9.
           05  WS-EDIT-AMT9            PIC Z(6)9.
           05  WS-EDIT-QTY             PIC Z(6)9.
           05  WS-EDIT-PRICE           PIC Z(6)9.
           05  WS-EDIT-DATE            PIC X(10).
           05  WS-MINUS-SIGN           PIC X(1).
      *================================================================*
      *  グループブレーク用前回値保存域                                 *
      *================================================================*
       01  WS-PREV-VALUES.
           05  WS-PREV-CUST-CODE-YAK   PIC X(7)         VALUE SPACES.
           05  WS-PREV-CUST-CODE-BAL   PIC X(7)         VALUE SPACES.
           05  WS-PREV-CUST-CODE-PL    PIC X(7)         VALUE SPACES.
      *================================================================*
      *  帳票フッター雁E�E��E�埁E                                            *
      *================================================================*
       01  WS-RPT001-TOTALS.
           05  WS-RPT001-TOTAL-AMT     PIC S9(15) COMP-3 VALUE ZERO.
           05  WS-RPT001-TOTAL-COMM    PIC S9(9) COMP-3  VALUE ZERO.
           05  WS-RPT001-TOTAL-TAX     PIC S9(9) COMP-3  VALUE ZERO.
           05  WS-RPT001-TOTAL-DEL     PIC S9(15) COMP-3 VALUE ZERO.
       01  WS-RPT002-TOTALS.
           05  WS-RPT002-TOTAL-ACQ     PIC S9(15) COMP-3 VALUE ZERO.
           05  WS-RPT002-TOTAL-EVAL    PIC S9(15) COMP-3 VALUE ZERO.
           05  WS-RPT002-TOTAL-PL      PIC S9(15) COMP-3 VALUE ZERO.
       01  WS-RPT003-TOTALS.
           05  WS-RPT003-TOTAL-PL      PIC S9(15) COMP-3 VALUE ZERO.
           05  WS-RPT003-TOTAL-EVAL-PL PIC S9(15) COMP-3 VALUE ZERO.
      *================================================================*
      *  顧客マスタチE�E�Eブル�E�E�E�最大100丁E�E��E��E�E�E�E                             *
      *================================================================*
       01  WS-CUST-TBL-CNT             PIC S9(7) COMP-3 VALUE ZERO.
       01  WS-CUST-TBL-IDX             PIC S9(7) COMP-3 VALUE ZERO.
       01  WS-CUST-FOUND               PIC X(1)         VALUE '0'.
           88  CUST-FOUND              VALUE '1'.
           88  CUST-NOT-FOUND          VALUE '0'.
       01  WS-CUST-TABLE.
           05  WS-CUST-ENTRY           OCCURS 1000000 TIMES
                                       ASCENDING KEY IS TB-CUST-CODE
                                       INDEXED BY WS-CUST-IDX.
               10  TB-CUST-CODE        PIC X(7).
               10  TB-CUST-NAME        PIC X(20).
               10  TB-CUST-ADDRESS1    PIC X(30).
               10  TB-CUST-ACCT-TYPE   PIC X(1).
      *================================================================*
      *  銘柄マスタチE�E�Eブル�E�E�E�最大5,000件�E�E�E�E                             *
      *================================================================*
       01  WS-STK-TBL-CNT              PIC S9(5) COMP-3 VALUE ZERO.
       01  WS-STK-TBL-IDX              PIC S9(5) COMP-3 VALUE ZERO.
       01  WS-STK-FOUND                PIC X(1)         VALUE '0'.
           88  STK-FOUND               VALUE '1'.
           88  STK-NOT-FOUND           VALUE '0'.
       01  WS-STK-TABLE.
           05  WS-STK-ENTRY            OCCURS 5000 TIMES
                                       ASCENDING KEY IS TB-STK-CODE
                                       INDEXED BY WS-STK-IDX.
               10  TB-STK-CODE         PIC X(6).
               10  TB-STK-NAME         PIC X(20).
               10  TB-STK-MARKET-KBN   PIC X(1).
               10  TB-STK-TRADE-UNIT   PIC S9(5) COMP-3.
      *================================================================*
      *  検索結果保存域                                                 *
      *================================================================*
       01  WS-FOUND-CUST.
           05  WS-FOUND-CUST-NAME      PIC X(20).
           05  WS-FOUND-CUST-ADDR1     PIC X(30).
           05  WS-FOUND-CUST-ACCT-TYPE PIC X(1).
       01  WS-FOUND-STK.
           05  WS-FOUND-STK-NAME       PIC X(20).
           05  WS-FOUND-STK-MARKET     PIC X(1).
      *================================================================*
      *  ログ出力作業埁E                                                *
      *================================================================*
       01  WS-LOG-WORK.
           05  WS-LOG-LINE             PIC X(133).
           05  WS-LOG-START-TIME       PIC X(8).
           05  WS-LOG-END-TIME         PIC X(8).
           05  WS-LOG-RPT001           PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-RPT002           PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-RPT003           PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-RPT004           PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-RPT005           PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-ERR-CNT          PIC ZZZ,ZZZ,ZZ9.
           05  WS-LOG-WARN-CNT         PIC ZZZ,ZZZ,ZZ9.
      *================================================================*
      *  処琁E�E��E�ラグ                                                     *
      *================================================================*
       01  WS-FLAGS.
           05  WS-ABEND-FLG            PIC X(1)         VALUE '0'.
               88  WS-ABEND            VALUE '1'.
               88  WS-NOT-ABEND        VALUE '0'.
           05  WS-WARN-FLG             PIC X(1)         VALUE '0'.
               88  WS-WARN             VALUE '1'.
               88  WS-NOT-WARN         VALUE '0'.
           05  WS-MONTH-END-FLG        PIC X(1)         VALUE '0'.
           05  WS-YEAR-END-FLG         PIC X(1)         VALUE '0'.
      *================================================================*
      *  カウンタ�E�E�E�EROCEDURE DIVISION用別名！E                          *
      *================================================================*
       01  WS-RPT001-CNT               PIC S9(9) COMP-3 VALUE ZERO.
       01  WS-RPT002-CNT               PIC S9(9) COMP-3 VALUE ZERO.
       01  WS-RPT003-CNT               PIC S9(9) COMP-3 VALUE ZERO.
       01  WS-RPT004-CNT               PIC S9(9) COMP-3 VALUE ZERO.
       01  WS-RPT005-CNT               PIC S9(9) COMP-3 VALUE ZERO.
       01  WS-ERR-CNT                  PIC S9(9) COMP-3 VALUE ZERO.
       01  WS-WARN-CNT                 PIC S9(9) COMP-3 VALUE ZERO.
      *================================================================*
      *  帳票制御変数�E�E�E�EROCEDURE DIVISION用別名！E                      *
      *================================================================*
       01  WS-LINE-CNT                 PIC S9(2) COMP-3 VALUE ZERO.
       01  WS-CUR-CUST-CODE            PIC X(7)         VALUE SPACES.
       01  WS-CUR-STK-CODE             PIC X(6)         VALUE SPACES.
      *================================================================*
      *  検索インチE�E��E�クス                                               *
      *================================================================*
       01  WS-SEARCH-IDX               PIC S9(7) COMP-3 VALUE ZERO.
      *================================================================*
      *  数値計算作業埁E                                                *
      *================================================================*
       01  WS-WORK-AMT                 PIC S9(15) COMP-3 VALUE ZERO.
      *================================================================*
      *  エラーレコード作業埁E                                          *
      *================================================================*
       01  WS-ERR-RECORD               PIC X(120).
      *================================================================*
      *  COMREALマッチング結果保存域（RV-002-006追加）                 *
      *================================================================*
       01  WS-COMREAL-WORK.
           05  WS-COMREAL-FOUND        PIC X(1)         VALUE '0'.
               88  COMREAL-FOUND       VALUE '1'.
               88  COMREAL-NOT-FOUND   VALUE '0'.
           05  WS-COMREAL-COMM-AMT     PIC S9(9) COMP-3 VALUE ZERO.
           05  WS-COMREAL-TAX-AMT      PIC S9(9) COMP-3 VALUE ZERO.
           05  WS-COMREAL-COMM-TOTAL   PIC S9(9) COMP-3 VALUE ZERO.
           05  WS-COMREAL-DELIVERY-AMT PIC S9(15) COMP-3 VALUE ZERO.

* Made with Bob

       PROCEDURE DIVISION.
       *================================================================*
       *  0000-MAIN-PROCESS                                             *
       *  メイン処琁E                                                    *
       *================================================================*
       0000-MAIN-PROCESS SECTION.
       0000-MAIN.
           PERFORM 1000-INIT-PROCESS
           IF WS-ABEND-FLG = '0'
               PERFORM 2000-LOAD-MASTER
           END-IF
           IF WS-ABEND-FLG = '0'
               PERFORM 3000-GEN-RPT001
           END-IF
           IF WS-ABEND-FLG = '0'
               PERFORM 4000-GEN-RPT002
           END-IF
           IF WS-ABEND-FLG = '0'
               PERFORM 6000-GEN-RPT003
           END-IF
           IF WS-ABEND-FLG = '0'
               IF WS-MONTH-END-FLG = '1'
                   PERFORM 7000-GEN-RPT004
               END-IF
           END-IF
           IF WS-ABEND-FLG = '0'
               IF WS-YEAR-END-FLG = '1'
                   PERFORM 8000-GEN-RPT005
               END-IF
           END-IF
           IF WS-ABEND-FLG = '0'
               PERFORM 8500-MERGE-RPTDATA
           END-IF
           PERFORM 9000-WRITE-RESULT-LOG
           PERFORM 9100-CLOSE-FILES
           IF WS-ABEND-FLG = '1'
               PERFORM 9900-ABEND-PROCESS
           ELSE
               IF WS-ERR-CNT > DC-MAX-ERROR-CNT
                   PERFORM 9800-FATAL-PROCESS
               ELSE
                   IF WS-ERR-CNT > ZEROS
                       PERFORM 9700-ERROR-PROCESS
                   ELSE
                       IF WS-WARN-FLG = '1'
                           PERFORM 9300-WARN-PROCESS
                       ELSE
                           PERFORM 9200-END-PROCESS
                       END-IF
                   END-IF
               END-IF
           END-IF
           STOP RUN.
       0000-MAIN-EXIT.
           EXIT.
       *================================================================*
       *  1000-INIT-PROCESS                                             *
       *  初期化�E琁E                                                    *
       *================================================================*
       1000-INIT-PROCESS SECTION.
       1000-INIT.
           MOVE FUNCTION CURRENT-DATE(9:6) TO WS-LOG-START-TIME
           MOVE '0'                        TO WS-ABEND-FLG
           MOVE '0'                        TO WS-WARN-FLG
           MOVE ZEROS                      TO WS-RPT001-CNT
           MOVE ZEROS                      TO WS-RPT002-CNT
           MOVE ZEROS                      TO WS-RPT003-CNT
           MOVE ZEROS                      TO WS-RPT004-CNT
           MOVE ZEROS                      TO WS-RPT005-CNT
           MOVE ZEROS                      TO WS-ERR-CNT
           MOVE ZEROS                      TO WS-WARN-CNT
           MOVE ZEROS                      TO WS-CUST-TBL-CNT
           MOVE ZEROS                      TO WS-STK-TBL-CNT
           OPEN INPUT  YAKJIN
                       CUSTBAL
                       PLREAL
                       PLEVAL
                       COMREAL
                       TAXREAL
                       PLCUM
                       WITHCUMY
                       CUSTMST
                       STKMST
                       NBATPRM
                OUTPUT RPTDATA
                       RPTERR
                       NBAT050L
                       RPT001WRK
                       RPT002WRK
                       RPT003WRK
                       RPT004WRK
                       RPT005WRK
           IF WS-YAKJIN-STATUS    NOT = DC-STATUS-NORMAL
           OR WS-CUSTBAL-STATUS   NOT = DC-STATUS-NORMAL
           OR WS-PLREAL-STATUS    NOT = DC-STATUS-NORMAL
           OR WS-PLEVAL-STATUS    NOT = DC-STATUS-NORMAL
           OR WS-COMREAL-STATUS   NOT = DC-STATUS-NORMAL
           OR WS-TAXREAL-STATUS   NOT = DC-STATUS-NORMAL
           OR WS-PLCUM-STATUS     NOT = DC-STATUS-NORMAL
           OR WS-WITHCUMY-STATUS  NOT = DC-STATUS-NORMAL
           OR WS-CUSTMST-STATUS   NOT = DC-STATUS-NORMAL
           OR WS-STKMST-STATUS    NOT = DC-STATUS-NORMAL
           OR WS-NBATPRM-STATUS   NOT = DC-STATUS-NORMAL
           OR WS-RPTDATA-STATUS   NOT = DC-STATUS-NORMAL
           OR WS-RPTERR-STATUS    NOT = DC-STATUS-NORMAL
           OR WS-NBAT050L-STATUS  NOT = DC-STATUS-NORMAL
           OR WS-RPT001WRK-STATUS NOT = DC-STATUS-NORMAL
           OR WS-RPT002WRK-STATUS NOT = DC-STATUS-NORMAL
           OR WS-RPT003WRK-STATUS NOT = DC-STATUS-NORMAL
           OR WS-RPT004WRK-STATUS NOT = DC-STATUS-NORMAL
           OR WS-RPT005WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 OPEN ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           ELSE
               READ NBATPRM
                   AT END
                       DISPLAY 'SECB050 NBATPRM EMPTY' UPON CONSOLE
                       PERFORM 9400-FILE-ERROR
                   NOT AT END
                       MOVE NBATPRM-PROC-DATE    TO WS-PROC-DATE
                       MOVE NBATPRM-MONTHEND-FLG    TO WS-MONTH-END-FLG
                       MOVE NBATPRM-YEAREND-FLG     TO WS-YEAR-END-FLG
               END-READ
           END-IF.
       1000-INIT-EXIT.
           EXIT.
       *================================================================*
       *  2000-LOAD-MASTER                                              *
       *  マスタチE�E�Eブルロード�E琁E                                       *
       *================================================================*
       2000-LOAD-MASTER SECTION.
       2000-LOAD.
           PERFORM 2100-LOAD-CUSTMST
           IF WS-ABEND-FLG = '0'
               PERFORM 2200-LOAD-STKMST
           END-IF.
       2000-LOAD-EXIT.
           EXIT.
       *================================================================*
       *  2100-LOAD-CUSTMST                                             *
       *  顧客マスタチE�E�EブルローチE                                       *
       *================================================================*
       2100-LOAD-CUSTMST SECTION.
       2100-LOAD-CUST.
           MOVE '0' TO WS-CUSTMST-EOF
           PERFORM UNTIL WS-CUSTMST-EOF = '1'
               READ CUSTMST
                   AT END
                       MOVE '1' TO WS-CUSTMST-EOF
                   NOT AT END
                       ADD 1 TO WS-CUST-TBL-CNT
                       IF WS-CUST-TBL-CNT > DC-MAX-CUST-CNT
                           DISPLAY 'SECB050 CUSTMST TABLE OVERFLOW'
                               UPON CONSOLE
                           PERFORM 9400-FILE-ERROR
                           MOVE '1' TO WS-CUSTMST-EOF
                       ELSE
                           MOVE CUSTMST-CUST-CODE
                               TO TB-CUST-CODE(WS-CUST-TBL-CNT)
                           MOVE CUSTMST-CUST-NAME
                               TO TB-CUST-NAME(WS-CUST-TBL-CNT)
                           MOVE CUSTMST-ADDRESS1
                               TO TB-CUST-ADDRESS1(WS-CUST-TBL-CNT)
                           MOVE CUSTMST-ACCT-TYPE
                               TO TB-CUST-ACCT-TYPE(WS-CUST-TBL-CNT)
                       END-IF
               END-READ
           END-PERFORM.
       2100-LOAD-CUST-EXIT.
           EXIT.
       *================================================================*
       *  2200-LOAD-STKMST                                              *
       *  銘柄マスタチE�E�EブルローチE                                       *
       *================================================================*
       2200-LOAD-STKMST SECTION.
       2200-LOAD-STK.
           MOVE '0' TO WS-STKMST-EOF
           PERFORM UNTIL WS-STKMST-EOF = '1'
               READ STKMST
                   AT END
                       MOVE '1' TO WS-STKMST-EOF
                   NOT AT END
                       ADD 1 TO WS-STK-TBL-CNT
                       IF WS-STK-TBL-CNT > DC-MAX-STK-CNT
                           DISPLAY 'SECB050 STKMST TABLE OVERFLOW'
                               UPON CONSOLE
                           PERFORM 9400-FILE-ERROR
                           MOVE '1' TO WS-STKMST-EOF
                       ELSE
                           MOVE STKMST-STK-CODE
                               TO TB-STK-CODE(WS-STK-TBL-CNT)
                           MOVE STKMST-STK-NAME
                               TO TB-STK-NAME(WS-STK-TBL-CNT)
                           MOVE STKMST-MARKET-KBN
                               TO TB-STK-MARKET-KBN(WS-STK-TBL-CNT)
                           MOVE STKMST-TRADE-UNIT
                               TO TB-STK-TRADE-UNIT(WS-STK-TBL-CNT)
                       END-IF
               END-READ
           END-PERFORM.
       2200-LOAD-STK-EXIT.
           EXIT.
       *================================================================*
       *  3000-GEN-RPT001                                               *
       *  取引報告書生�E処琁E                                             *
       *================================================================*
       3000-GEN-RPT001 SECTION.
       3000-GEN-R001.
           MOVE '0'   TO WS-YAKJIN-EOF
*          RV-004-002: COMREALのEOFフラグを明示的にリセット（WS-YAKJIN-EOFと同様）
*          【理由】'1'のまま処理が始まると4400-SEARCH-COMREALの検索が全件スキップされ
*                  手数料・消費税・受渡金額が帳票に出力されないバグになるため
           MOVE '0'   TO WS-COMREAL-EOF
           MOVE SPACES TO WS-CUR-CUST-CODE
           MOVE ZEROS TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT
           PERFORM UNTIL WS-YAKJIN-EOF = '1'
               READ YAKJIN
                   AT END
                       MOVE '1' TO WS-YAKJIN-EOF
                   NOT AT END
                       PERFORM 3100-PROC-RPT001
               END-READ
           END-PERFORM
           IF WS-CUR-CUST-CODE NOT = SPACES
               PERFORM 3400-WRITE-RPT001-FTR
           END-IF.
       3000-GEN-R001-EXIT.
           EXIT.
       *================================================================*
       *  3100-PROC-RPT001                                              *
       *  取引報告書レコード�E琁E                                         *
       *================================================================*
       3100-PROC-RPT001 SECTION.
       3100-PROC-R001.
     *----------------------------------------------------------------*
     *  RV-002-011: 受渡日=処理日付 かつ 約定状態='1'のみ処理        *
     *----------------------------------------------------------------*
           IF YAKJIN-DELIVERY-DATE NOT = WS-PROC-DATE
               GO TO 3100-PROC-R001-EXIT
           END-IF
           IF NOT YAKJIN-CONFIRMED
               GO TO 3100-PROC-R001-EXIT
           END-IF
           IF YAKJIN-CUST-CODE NOT = WS-CUR-CUST-CODE
               IF WS-CUR-CUST-CODE NOT = SPACES
                   PERFORM 3400-WRITE-RPT001-FTR
               END-IF
               MOVE YAKJIN-CUST-CODE TO WS-CUR-CUST-CODE
               PERFORM 3200-WRITE-RPT001-HDR
           END-IF
           PERFORM 3300-WRITE-RPT001-DTL.
       3100-PROC-R001-EXIT.
           EXIT.
       *================================================================*
       *  3200-WRITE-RPT001-HDR                                         *
       *  取引報告書ヘッダ出劁E                                           *
       *================================================================*
       3200-WRITE-RPT001-HDR SECTION.
       3200-WRITE-R001-HDR.
           ADD 1 TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT
           MOVE SPACES TO RPT001WRK-RECORD
           MOVE DC-REC-TYPE-HDR TO RPT001WRK-REC-TYPE
           MOVE DC-RPT001-ID    TO RPT001WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT001WRK-PAGE-NO
           MOVE WS-PROC-DATE    TO RPT001WRK-PRINT-DATA
           MOVE WS-CUR-CUST-CODE TO RPT001WRK-CUST-CODE
           PERFORM 2300-SEARCH-CUSTMST
           MOVE WS-FOUND-CUST-NAME  TO RPT001WRK-PRINT-DATA
           MOVE WS-FOUND-CUST-ADDR1 TO RPT001WRK-PRINT-DATA
           WRITE RPT001WRK-RECORD
           IF WS-RPT001WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT001WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-RPT001-CNT.
       3200-WRITE-R001-HDR-EXIT.
           EXIT.
       *================================================================*
       *  3300-WRITE-RPT001-DTL                                         *
       *  取引報告書明細出劁E                                             *
       *================================================================*
       3300-WRITE-RPT001-DTL SECTION.
       3300-WRITE-R001-DTL.
      *----------------------------------------------------------------*
      *  RV-002-006: COMREALマッチング処理追加                         *
      *  YAKJIN-EXEC-NOとCOMREAL-EXEC-NOで突合し手数料情報を取得する   *
      *----------------------------------------------------------------*
           PERFORM 4400-SEARCH-COMREAL
           IF WS-LINE-CNT >= DC-MAX-LINE-PER-PAGE
               PERFORM 3350-WRITE-RPT001-PAGE
               PERFORM 3200-WRITE-RPT001-HDR
           END-IF
           MOVE SPACES TO RPT001WRK-RECORD
           MOVE DC-REC-TYPE-DTL TO RPT001WRK-REC-TYPE
           MOVE DC-RPT001-ID    TO RPT001WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT001WRK-PAGE-NO
           MOVE YAKJIN-EXEC-DATE        TO RPT001WRK-PRINT-DATA
           MOVE YAKJIN-STK-CODE         TO RPT001WRK-PRINT-DATA
           MOVE YAKJIN-STK-CODE         TO WS-CUR-STK-CODE
           PERFORM 2400-SEARCH-STKMST
           MOVE WS-FOUND-STK-NAME       TO RPT001WRK-PRINT-DATA
           MOVE YAKJIN-SELL-BUY-KBN     TO RPT001WRK-PRINT-DATA
           MOVE YAKJIN-EXEC-QTY         TO RPT001WRK-PRINT-DATA
           MOVE YAKJIN-EXEC-PRICE       TO RPT001WRK-PRINT-DATA
           MOVE YAKJIN-EXEC-AMT         TO RPT001WRK-PRINT-DATA
           MOVE WS-COMREAL-COMM-AMT     TO RPT001WRK-PRINT-DATA
           MOVE WS-COMREAL-TAX-AMT      TO RPT001WRK-PRINT-DATA
           MOVE WS-COMREAL-DELIVERY-AMT TO RPT001WRK-PRINT-DATA
           ADD WS-COMREAL-COMM-AMT      TO WS-RPT001-TOTAL-COMM
           ADD WS-COMREAL-TAX-AMT       TO WS-RPT001-TOTAL-TAX
           ADD WS-COMREAL-DELIVERY-AMT  TO WS-RPT001-TOTAL-DEL
           WRITE RPT001WRK-RECORD
           IF WS-RPT001WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT001WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-LINE-CNT
           ADD 1 TO WS-RPT001-CNT.
       3300-WRITE-R001-DTL-EXIT.
           EXIT.
       *================================================================*
       *  3350-WRITE-RPT001-PAGE                                        *
       *  取引報告書改ペ�Eジ出劁E                                         *
       *================================================================*
       3350-WRITE-RPT001-PAGE SECTION.
       3350-WRITE-R001-PAGE.
           MOVE SPACES TO RPT001WRK-RECORD
           MOVE DC-REC-TYPE-PAGE TO RPT001WRK-REC-TYPE
           MOVE DC-RPT001-ID     TO RPT001WRK-RPT-ID
           MOVE WS-PAGE-NO       TO RPT001WRK-PAGE-NO
           WRITE RPT001WRK-RECORD
           IF WS-RPT001WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT001WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE ZEROS TO WS-LINE-CNT.
       3350-WRITE-R001-PAGE-EXIT.
           EXIT.
       *================================================================*
       *  3400-WRITE-RPT001-FTR                                         *
       *  取引報告書フッタ出劁E                                           *
       *================================================================*
       3400-WRITE-RPT001-FTR SECTION.
       3400-WRITE-R001-FTR.
           MOVE SPACES TO RPT001WRK-RECORD
           MOVE DC-REC-TYPE-FTR TO RPT001WRK-REC-TYPE
           MOVE DC-RPT001-ID    TO RPT001WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT001WRK-PAGE-NO
           MOVE WS-CUR-CUST-CODE TO RPT001WRK-CUST-CODE
           WRITE RPT001WRK-RECORD
           IF WS-RPT001WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT001WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-RPT001-CNT
           MOVE ZEROS TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT.
       3400-WRITE-R001-FTR-EXIT.
           EXIT.
       *================================================================*
       *  4000-GEN-RPT002                                               *
       *  残高報告書生�E処琁E                                             *
       *================================================================*
       4000-GEN-RPT002 SECTION.
       4000-GEN-R002.
           MOVE '0'   TO WS-CUSTBAL-EOF
           MOVE SPACES TO WS-CUR-CUST-CODE
           MOVE ZEROS TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT
           PERFORM UNTIL WS-CUSTBAL-EOF = '1'
               READ CUSTBAL
                   AT END
                       MOVE '1' TO WS-CUSTBAL-EOF
                   NOT AT END
                       PERFORM 4100-PROC-RPT002
               END-READ
           END-PERFORM
           IF WS-CUR-CUST-CODE NOT = SPACES
               PERFORM 5400-WRITE-RPT002-FTR
           END-IF.
       4000-GEN-R002-EXIT.
           EXIT.
       *================================================================*
       *  4100-PROC-RPT002                                              *
       *  残高報告書レコード�E琁E                                         *
       *================================================================*
       4100-PROC-RPT002 SECTION.
       4100-PROC-R002.
     *----------------------------------------------------------------*
     *  RV-002-010: 保有数量=0のレコードはスキップ                   *
     *----------------------------------------------------------------*
           IF CUSTBAL-HOLD-QTY = ZEROS
               GO TO 4100-PROC-R002-EXIT
           END-IF
           IF CUSTBAL-CUST-CODE NOT = WS-CUR-CUST-CODE
               IF WS-CUR-CUST-CODE NOT = SPACES
                   PERFORM 5400-WRITE-RPT002-FTR
               END-IF
               MOVE CUSTBAL-CUST-CODE TO WS-CUR-CUST-CODE
               PERFORM 5100-WRITE-RPT002-HDR
           END-IF
           PERFORM 5200-WRITE-RPT002-DTL.
       4100-PROC-R002-EXIT.
           EXIT.

       *================================================================*
       *  2300-SEARCH-CUSTMST                                           *
       *  顧客マスタチE�E�Eブル検索                                          *
       *================================================================*
       2300-SEARCH-CUSTMST SECTION.
       2300-SEARCH-CUST.
     *----------------------------------------------------------------*
     *  RV-001-005: SEARCH ALL（二分探索）に変更                      *
     *  RV-002-003: 未登録時 E201 警告処理追加                        *
     *----------------------------------------------------------------*
           MOVE SPACES TO WS-FOUND-CUST-NAME
           MOVE SPACES TO WS-FOUND-CUST-ADDR1
           MOVE SPACES TO WS-FOUND-CUST-ACCT-TYPE
           SEARCH ALL WS-CUST-ENTRY
               AT END
     *             E201: 顧客マスタ未登録
                   MOVE '顧客名不明              ' TO WS-FOUND-CUST-NAME
                   MOVE SPACES                     TO WS-FOUND-CUST-ADDR1
                   MOVE SPACES                     TO WS-FOUND-CUST-ACCT-TYPE
                   STRING 'E201 CUST-NOT-FOUND CUST='
                          WS-CUR-CUST-CODE
                          DELIMITED SIZE
                          INTO WS-ERR-RECORD
                   WRITE RPTERR-RECORD FROM WS-ERR-RECORD
                   MOVE '1' TO WS-WARN-FLG
                   ADD 1 TO WS-WARN-CNT
               WHEN TB-CUST-CODE(WS-CUST-IDX) = WS-CUR-CUST-CODE
                   MOVE TB-CUST-NAME(WS-CUST-IDX)
                       TO WS-FOUND-CUST-NAME
                   MOVE TB-CUST-ADDRESS1(WS-CUST-IDX)
                       TO WS-FOUND-CUST-ADDR1
                   MOVE TB-CUST-ACCT-TYPE(WS-CUST-IDX)
                       TO WS-FOUND-CUST-ACCT-TYPE
           END-SEARCH.
       2300-SEARCH-CUST-EXIT.
           EXIT.
     *================================================================*
     *  2400-SEARCH-STKMST                                            *
     *  銘柄マスタテーブル検索                                        *
     *================================================================*
       2400-SEARCH-STKMST SECTION.
       2400-SEARCH-STK.
     *----------------------------------------------------------------*
     *  RV-001-006: SEARCH ALL（二分探索）に変更                      *
     *  RV-002-003: 未登録時 E202 警告処理追加                        *
     *----------------------------------------------------------------*
           MOVE SPACES TO WS-FOUND-STK-NAME
           MOVE SPACES TO WS-FOUND-STK-MARKET
           SEARCH ALL WS-STK-ENTRY
               AT END
     *             E202: 銘柄マスタ未登録
                   MOVE '銘柄名不明          ' TO WS-FOUND-STK-NAME
                   MOVE SPACES                 TO WS-FOUND-STK-MARKET
                   STRING 'E202 STK-NOT-FOUND STK='
                          WS-CUR-STK-CODE
                          DELIMITED SIZE
                          INTO WS-ERR-RECORD
                   WRITE RPTERR-RECORD FROM WS-ERR-RECORD
                   MOVE '1' TO WS-WARN-FLG
                   ADD 1 TO WS-WARN-CNT
               WHEN TB-STK-CODE(WS-STK-IDX) = WS-CUR-STK-CODE
                   MOVE TB-STK-NAME(WS-STK-IDX)
                       TO WS-FOUND-STK-NAME
                   MOVE TB-STK-MARKET-KBN(WS-STK-IDX)
                       TO WS-FOUND-STK-MARKET
           END-SEARCH.
       2400-SEARCH-STK-EXIT.
           EXIT.
       *================================================================*
       *  4400-SEARCH-COMREAL                                           *
       *  手数料計算結果ファイル検索（約定番号でマッチング）            *
       *  RV-002-006: 新規追加                                          *
       *================================================================*
       4400-SEARCH-COMREAL SECTION.
       4400-SEARCH-COM.
      *----------------------------------------------------------------*
      *  COMREALから当約定番号のレコードを検索する                     *
      *  COMREALはYAKJINと同じ顧客コード・約定番号順にソート済み       *
      *----------------------------------------------------------------*
           MOVE ZEROS TO WS-COMREAL-COMM-AMT
           MOVE ZEROS TO WS-COMREAL-TAX-AMT
           MOVE ZEROS TO WS-COMREAL-COMM-TOTAL
           MOVE ZEROS TO WS-COMREAL-DELIVERY-AMT
           MOVE '0'   TO WS-COMREAL-FOUND
           PERFORM UNTIL WS-COMREAL-EOF = '1'
                      OR COMREAL-CUST-CODE > YAKJIN-CUST-CODE
                      OR (COMREAL-CUST-CODE = YAKJIN-CUST-CODE
                         AND COMREAL-EXEC-NO > YAKJIN-EXEC-NO)
               IF COMREAL-CUST-CODE = YAKJIN-CUST-CODE
                  AND COMREAL-EXEC-NO = YAKJIN-EXEC-NO
                   MOVE COMREAL-COMM-AMT     TO WS-COMREAL-COMM-AMT
                   MOVE COMREAL-TAX-AMT      TO WS-COMREAL-TAX-AMT
                   MOVE COMREAL-COMM-TOTAL   TO WS-COMREAL-COMM-TOTAL
                   MOVE COMREAL-DELIVERY-AMT TO WS-COMREAL-DELIVERY-AMT
                   MOVE '1'                  TO WS-COMREAL-FOUND
      *             RV-003-002: マッチング成功後は次レコードを先読みして
      *             ループを抜ける（COMREALは約定番号単位で1件のみ）
                   READ COMREAL
                       AT END
                           MOVE '1' TO WS-COMREAL-EOF
                       NOT AT END
                           CONTINUE
                   END-READ
                   GO TO 4400-SEARCH-COM-EXIT
               ELSE
                   READ COMREAL
                       AT END
                           MOVE '1' TO WS-COMREAL-EOF
                       NOT AT END
                           CONTINUE
                   END-READ
               END-IF
           END-PERFORM.
       4400-SEARCH-COM-EXIT.
           EXIT.
       *================================================================*
       *  5100-WRITE-RPT002-HDR                                         *
       *  残高報告書ヘッダ出劁E                                           *
       *================================================================*
       5100-WRITE-RPT002-HDR SECTION.
       5100-WRITE-R002-HDR.
           ADD 1 TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT
           MOVE SPACES TO RPT002WRK-RECORD
           MOVE DC-REC-TYPE-HDR TO RPT002WRK-REC-TYPE
           MOVE DC-RPT002-ID    TO RPT002WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT002WRK-PAGE-NO
           MOVE WS-PROC-DATE    TO RPT002WRK-PRINT-DATA
           MOVE WS-CUR-CUST-CODE TO RPT002WRK-CUST-CODE
           PERFORM 2300-SEARCH-CUSTMST
           MOVE WS-FOUND-CUST-NAME  TO RPT002WRK-PRINT-DATA
           MOVE WS-FOUND-CUST-ADDR1 TO RPT002WRK-PRINT-DATA
           WRITE RPT002WRK-RECORD
           IF WS-RPT002WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT002WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-RPT002-CNT.
       5100-WRITE-R002-HDR-EXIT.
           EXIT.
       *================================================================*
       *  5200-WRITE-RPT002-DTL                                         *
       *  残高報告書明細出劁E                                             *
       *================================================================*
       5200-WRITE-RPT002-DTL SECTION.
       5200-WRITE-R002-DTL.
           IF WS-LINE-CNT >= DC-MAX-LINE-PER-PAGE
               PERFORM 5250-WRITE-RPT002-PAGE
               PERFORM 5100-WRITE-RPT002-HDR
           END-IF
           MOVE SPACES TO RPT002WRK-RECORD
           MOVE DC-REC-TYPE-DTL  TO RPT002WRK-REC-TYPE
           MOVE DC-RPT002-ID     TO RPT002WRK-RPT-ID
           MOVE WS-PAGE-NO       TO RPT002WRK-PAGE-NO
           MOVE CUSTBAL-STK-CODE      TO RPT002WRK-PRINT-DATA
           MOVE CUSTBAL-STK-CODE      TO WS-CUR-STK-CODE
           PERFORM 2400-SEARCH-STKMST
           MOVE WS-FOUND-STK-NAME   TO RPT002WRK-PRINT-DATA
           MOVE CUSTBAL-HOLD-QTY          TO RPT002WRK-PRINT-DATA
           MOVE CUSTBAL-ACQ-PRICE         TO RPT002WRK-PRINT-DATA
           MOVE CUSTBAL-ACQ-AMT       TO RPT002WRK-PRINT-DATA
           MOVE CUSTBAL-EVAL-PRICE     TO RPT002WRK-PRINT-DATA
           MOVE CUSTBAL-EVAL-AMT       TO RPT002WRK-PRINT-DATA
           COMPUTE WS-WORK-AMT = CUSTBAL-EVAL-AMT - CUSTBAL-ACQ-AMT
               ON SIZE ERROR
                   DISPLAY 'SECB050 COMPUTE SIZE ERROR RPT002'
                       UPON CONSOLE
                   MOVE ZEROS TO WS-WORK-AMT
           END-COMPUTE
           IF WS-WORK-AMT < ZEROS
               MOVE '△' TO RPT002WRK-PRINT-DATA
               COMPUTE RPT002WRK-PRINT-DATA = WS-WORK-AMT * -1
                   ON SIZE ERROR
                       MOVE ZEROS TO RPT002WRK-PRINT-DATA
               END-COMPUTE
           ELSE
               MOVE SPACES TO RPT002WRK-PRINT-DATA
               MOVE WS-WORK-AMT TO RPT002WRK-PRINT-DATA
           END-IF
           WRITE RPT002WRK-RECORD
           IF WS-RPT002WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT002WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-LINE-CNT
           ADD 1 TO WS-RPT002-CNT.
       5200-WRITE-R002-DTL-EXIT.
           EXIT.
       *================================================================*
       *  5250-WRITE-RPT002-PAGE                                        *
       *  残高報告書改ペ�Eジ出劁E                                         *
       *================================================================*
       5250-WRITE-RPT002-PAGE SECTION.
       5250-WRITE-R002-PAGE.
           MOVE SPACES TO RPT002WRK-RECORD
           MOVE DC-REC-TYPE-PAGE TO RPT002WRK-REC-TYPE
           MOVE DC-RPT002-ID     TO RPT002WRK-RPT-ID
           MOVE WS-PAGE-NO       TO RPT002WRK-PAGE-NO
           WRITE RPT002WRK-RECORD
           IF WS-RPT002WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT002WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE ZEROS TO WS-LINE-CNT.
       5250-WRITE-R002-PAGE-EXIT.
           EXIT.
       *================================================================*
       *  5400-WRITE-RPT002-FTR                                         *
       *  残高報告書フッタ出劁E                                           *
       *================================================================*
       5400-WRITE-RPT002-FTR SECTION.
       5400-WRITE-R002-FTR.
           MOVE SPACES TO RPT002WRK-RECORD
           MOVE DC-REC-TYPE-FTR TO RPT002WRK-REC-TYPE
           MOVE DC-RPT002-ID    TO RPT002WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT002WRK-PAGE-NO
           MOVE WS-CUR-CUST-CODE TO RPT002WRK-CUST-CODE
           WRITE RPT002WRK-RECORD
           IF WS-RPT002WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT002WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-RPT002-CNT
           MOVE ZEROS TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT.
       5400-WRITE-R002-FTR-EXIT.
           EXIT.

       *================================================================*
       *  6000-GEN-RPT003                                               *
       *  損益計算書生成処理                                             *
       *  RV-002-001: PLEVAL・TAXREALのマッチング処理を追加             *
       *================================================================*
       6000-GEN-RPT003 SECTION.
       6000-GEN-R003.
           MOVE '0'   TO WS-PLREAL-EOF
           MOVE '0'   TO WS-PLEVAL-EOF
           MOVE '0'   TO WS-TAXREAL-EOF
           MOVE SPACES TO WS-CUR-CUST-CODE
           MOVE ZEROS TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT
      *----------------------------------------------------------------*
      *  PLEVALの先頭レコードを先読みしておく                          *
      *----------------------------------------------------------------*
           READ PLEVAL
               AT END
                   MOVE '1' TO WS-PLEVAL-EOF
               NOT AT END
                   CONTINUE
           END-READ
      *----------------------------------------------------------------*
      *  TAXREALの先頭レコードを先読みしておく                         *
      *----------------------------------------------------------------*
           READ TAXREAL
               AT END
                   MOVE '1' TO WS-TAXREAL-EOF
               NOT AT END
                   CONTINUE
           END-READ
           PERFORM UNTIL WS-PLREAL-EOF = '1'
               READ PLREAL
                   AT END
                       MOVE '1' TO WS-PLREAL-EOF
                   NOT AT END
                       PERFORM 6100-PROC-RPT003
               END-READ
           END-PERFORM
      *----------------------------------------------------------------*
      *  最終顧客の評価損益・税務情報・フッターを出力する              *
      *  RV-003-001: 6400/6500の呼び出しが抜けていたため追加           *
      *----------------------------------------------------------------*
           IF WS-CUR-CUST-CODE NOT = SPACES
               PERFORM 6400-WRITE-RPT003-EVAL
               PERFORM 6500-WRITE-RPT003-TAX
               PERFORM 6600-WRITE-RPT003-FTR
           END-IF.
       6000-GEN-R003-EXIT.
           EXIT.
       *================================================================*
       *  6100-PROC-RPT003                                              *
       *  損益計算書レコード処理                                         *
       *  RV-002-001: PLEVAL・TAXREALマッチング処理追加                 *
       *================================================================*
       6100-PROC-RPT003 SECTION.
       6100-PROC-R003.
           IF PLREAL-CUST-CODE NOT = WS-CUR-CUST-CODE
               IF WS-CUR-CUST-CODE NOT = SPACES
      *----------------------------------------------------------------*
      *  顧客ブレーク時：評価損益・税務情報を出力してからフッター出力  *
      *----------------------------------------------------------------*
                   PERFORM 6400-WRITE-RPT003-EVAL
                   PERFORM 6500-WRITE-RPT003-TAX
                   PERFORM 6600-WRITE-RPT003-FTR
               END-IF
               MOVE PLREAL-CUST-CODE TO WS-CUR-CUST-CODE
               PERFORM 6200-WRITE-RPT003-HDR
           END-IF
           PERFORM 6300-WRITE-RPT003-PL.
       6100-PROC-R003-EXIT.
           EXIT.
       *================================================================*
       *  6200-WRITE-RPT003-HDR                                         *
       *  損益計算書ヘッダ出劁E                                           *
       *================================================================*
       6200-WRITE-RPT003-HDR SECTION.
       6200-WRITE-R003-HDR.
           ADD 1 TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT
           MOVE SPACES TO RPT003WRK-RECORD
           MOVE DC-REC-TYPE-HDR TO RPT003WRK-REC-TYPE
           MOVE DC-RPT003-ID    TO RPT003WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT003WRK-PAGE-NO
           MOVE WS-PROC-DATE    TO RPT003WRK-PRINT-DATA
           MOVE WS-CUR-CUST-CODE TO RPT003WRK-CUST-CODE
           PERFORM 2300-SEARCH-CUSTMST
           MOVE WS-FOUND-CUST-NAME  TO RPT003WRK-PRINT-DATA
           MOVE WS-FOUND-CUST-ADDR1 TO RPT003WRK-PRINT-DATA
           WRITE RPT003WRK-RECORD
           IF WS-RPT003WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT003WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-RPT003-CNT.
       6200-WRITE-R003-HDR-EXIT.
           EXIT.
       *================================================================*
       *  6300-WRITE-RPT003-PL                                          *
       *  損益計算書損益明細出劁E                                         *
       *================================================================*
       6300-WRITE-RPT003-PL SECTION.
       6300-WRITE-R003-PL.
           IF WS-LINE-CNT >= DC-MAX-LINE-PER-PAGE
               PERFORM 6350-WRITE-RPT003-PAGE
               PERFORM 6200-WRITE-RPT003-HDR
           END-IF
           MOVE SPACES TO RPT003WRK-RECORD
           MOVE DC-REC-TYPE-DTL  TO RPT003WRK-REC-TYPE
           MOVE DC-RPT003-ID     TO RPT003WRK-RPT-ID
           MOVE WS-PAGE-NO       TO RPT003WRK-PAGE-NO
           MOVE PLREAL-STK-CODE      TO RPT003WRK-PRINT-DATA
           MOVE PLREAL-STK-CODE      TO WS-CUR-STK-CODE
           PERFORM 2400-SEARCH-STKMST
           MOVE WS-FOUND-STK-NAME   TO RPT003WRK-PRINT-DATA
           MOVE PLREAL-EXEC-DATE         TO RPT003WRK-PRINT-DATA
           MOVE PLREAL-SELL-QTY          TO RPT003WRK-PRINT-DATA
           MOVE PLREAL-SELL-PRICE        TO RPT003WRK-PRINT-DATA
           MOVE PLREAL-SELL-AMT          TO RPT003WRK-PRINT-DATA
           MOVE PLREAL-ACQ-AMT          TO RPT003WRK-PRINT-DATA
           COMPUTE WS-WORK-AMT = PLREAL-SELL-AMT - PLREAL-ACQ-AMT
               ON SIZE ERROR
                   DISPLAY 'SECB050 COMPUTE SIZE ERROR RPT003-PL'
                       UPON CONSOLE
                   MOVE ZEROS TO WS-WORK-AMT
           END-COMPUTE
           IF WS-WORK-AMT < ZEROS
               MOVE '△' TO RPT003WRK-PRINT-DATA
               COMPUTE RPT003WRK-PRINT-DATA = WS-WORK-AMT * -1
                   ON SIZE ERROR
                       MOVE ZEROS TO RPT003WRK-PRINT-DATA
               END-COMPUTE
           ELSE
               MOVE SPACES TO RPT003WRK-PRINT-DATA
               MOVE WS-WORK-AMT TO RPT003WRK-PRINT-DATA
           END-IF
           WRITE RPT003WRK-RECORD
           IF WS-RPT003WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT003WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-LINE-CNT
           ADD 1 TO WS-RPT003-CNT.
       6300-WRITE-R003-PL-EXIT.
           EXIT.
       *================================================================*
       *  6350-WRITE-RPT003-PAGE                                        *
       *  損益計算書改ペ�Eジ出劁E                                         *
       *================================================================*
       6350-WRITE-RPT003-PAGE SECTION.
       6350-WRITE-R003-PAGE.
           MOVE SPACES TO RPT003WRK-RECORD
           MOVE DC-REC-TYPE-PAGE TO RPT003WRK-REC-TYPE
           MOVE DC-RPT003-ID     TO RPT003WRK-RPT-ID
           MOVE WS-PAGE-NO       TO RPT003WRK-PAGE-NO
           WRITE RPT003WRK-RECORD
           IF WS-RPT003WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT003WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE ZEROS TO WS-LINE-CNT.
       6350-WRITE-R003-PAGE-EXIT.
           EXIT.
       *================================================================*
       *  6400-WRITE-RPT003-EVAL                                        *
       *  損益計算書評価損益明細出力                                     *
       *  RV-002-001: PLEVALマッチング処理（新規追加）                  *
       *================================================================*
       6400-WRITE-RPT003-EVAL SECTION.
       6400-WRITE-R003-EVAL.
      *----------------------------------------------------------------*
      *  PLEVALから当顧客の評価損益レコードを全件出力する              *
      *----------------------------------------------------------------*
           PERFORM UNTIL WS-PLEVAL-EOF = '1'
                      OR PLEVAL-CUST-CODE > WS-CUR-CUST-CODE
               IF PLEVAL-CUST-CODE = WS-CUR-CUST-CODE
                   IF WS-LINE-CNT >= DC-MAX-LINE-PER-PAGE
                       PERFORM 6350-WRITE-RPT003-PAGE
                       PERFORM 6200-WRITE-RPT003-HDR
                   END-IF
                   MOVE SPACES TO RPT003WRK-RECORD
                   MOVE DC-REC-TYPE-DTL  TO RPT003WRK-REC-TYPE
                   MOVE DC-RPT003-ID     TO RPT003WRK-RPT-ID
                   MOVE WS-PAGE-NO       TO RPT003WRK-PAGE-NO
                   MOVE PLEVAL-STK-CODE      TO RPT003WRK-PRINT-DATA
                   MOVE PLEVAL-STK-CODE      TO WS-CUR-STK-CODE
                   PERFORM 2400-SEARCH-STKMST
                   MOVE WS-FOUND-STK-NAME   TO RPT003WRK-PRINT-DATA
                   MOVE PLEVAL-HOLD-QTY      TO RPT003WRK-PRINT-DATA
                   MOVE PLEVAL-ACQ-PRICE     TO RPT003WRK-PRINT-DATA
                   MOVE PLEVAL-EVAL-PRICE    TO RPT003WRK-PRINT-DATA
                   MOVE PLEVAL-EVAL-AMT      TO RPT003WRK-PRINT-DATA
                   IF PLEVAL-EVAL-PL < ZEROS
                       MOVE '△' TO RPT003WRK-PRINT-DATA
                       COMPUTE RPT003WRK-PRINT-DATA = PLEVAL-EVAL-PL * -1
                           ON SIZE ERROR
                               MOVE ZEROS TO RPT003WRK-PRINT-DATA
                       END-COMPUTE
                   ELSE
                       MOVE SPACES TO RPT003WRK-PRINT-DATA
                       MOVE PLEVAL-EVAL-PL TO RPT003WRK-PRINT-DATA
                   END-IF
                   WRITE RPT003WRK-RECORD
                   IF WS-RPT003WRK-STATUS NOT = DC-STATUS-NORMAL
                       DISPLAY 'SECB050 RPT003WRK WRITE ERROR(EVAL)'
                           UPON CONSOLE
                       PERFORM 9400-FILE-ERROR
                   END-IF
                   ADD 1 TO WS-LINE-CNT
                   ADD 1 TO WS-RPT003-CNT
                   ADD PLEVAL-EVAL-PL TO WS-RPT003-TOTAL-EVAL-PL
               END-IF
               READ PLEVAL
                   AT END
                       MOVE '1' TO WS-PLEVAL-EOF
                   NOT AT END
                       CONTINUE
               END-READ
           END-PERFORM.
       6400-WRITE-R003-EVAL-EXIT.
           EXIT.
       *================================================================*
       *  6500-WRITE-RPT003-TAX                                         *
       *  損益計算書税務情報出力                                         *
       *  RV-002-001: TAXREALマッチング処理（新規追加）                 *
       *================================================================*
       6500-WRITE-RPT003-TAX SECTION.
       6500-WRITE-R003-TAX.
      *----------------------------------------------------------------*
      *  TAXREALから当顧客の税務情報レコードを出力する（1件のみ）      *
      *----------------------------------------------------------------*
           PERFORM UNTIL WS-TAXREAL-EOF = '1'
                      OR TAXREAL-CUST-CODE > WS-CUR-CUST-CODE
               IF TAXREAL-CUST-CODE = WS-CUR-CUST-CODE
                   IF WS-LINE-CNT >= DC-MAX-LINE-PER-PAGE
                       PERFORM 6350-WRITE-RPT003-PAGE
                       PERFORM 6200-WRITE-RPT003-HDR
                   END-IF
                   MOVE SPACES TO RPT003WRK-RECORD
                   MOVE DC-REC-TYPE-DTL  TO RPT003WRK-REC-TYPE
                   MOVE DC-RPT003-ID     TO RPT003WRK-RPT-ID
                   MOVE WS-PAGE-NO       TO RPT003WRK-PAGE-NO
                   MOVE TAXREAL-SELL-CNT         TO RPT003WRK-PRINT-DATA
                   MOVE TAXREAL-SELL-AMT         TO RPT003WRK-PRINT-DATA
                   MOVE TAXREAL-PL-AMT           TO RPT003WRK-PRINT-DATA
                   MOVE TAXREAL-WITHHOLDING-TAX  TO RPT003WRK-PRINT-DATA
                   MOVE TAXREAL-ACTUAL-TAX       TO RPT003WRK-PRINT-DATA
                   MOVE TAXREAL-OVER-UNDER-TAX   TO RPT003WRK-PRINT-DATA
                   WRITE RPT003WRK-RECORD
                   IF WS-RPT003WRK-STATUS NOT = DC-STATUS-NORMAL
                       DISPLAY 'SECB050 RPT003WRK WRITE ERROR(TAX)'
                           UPON CONSOLE
                       PERFORM 9400-FILE-ERROR
                   END-IF
                   ADD 1 TO WS-LINE-CNT
                   ADD 1 TO WS-RPT003-CNT
               END-IF
               READ TAXREAL
                   AT END
                       MOVE '1' TO WS-TAXREAL-EOF
                   NOT AT END
                       CONTINUE
               END-READ
           END-PERFORM.
       6500-WRITE-R003-TAX-EXIT.
           EXIT.
       *================================================================*
       *  6600-WRITE-RPT003-FTR                                         *
       *  損益計算書フッタ出力                                           *
       *================================================================*
       6600-WRITE-RPT003-FTR SECTION.
       6600-WRITE-R003-FTR.
           MOVE SPACES TO RPT003WRK-RECORD
           MOVE DC-REC-TYPE-FTR TO RPT003WRK-REC-TYPE
           MOVE DC-RPT003-ID    TO RPT003WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT003WRK-PAGE-NO
           MOVE WS-CUR-CUST-CODE TO RPT003WRK-CUST-CODE
           WRITE RPT003WRK-RECORD
           IF WS-RPT003WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT003WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-RPT003-CNT
           MOVE ZEROS TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT.
       6600-WRITE-R003-FTR-EXIT.
           EXIT.
       *================================================================*
       *  7000-GEN-RPT004                                               *
       *  月次取引�E細書生�E処琁E�E��E�月末フラグ='1'時�Eみ実行！E              *
       *================================================================*
       7000-GEN-RPT004 SECTION.
       7000-GEN-R004.
           MOVE '0'   TO WS-PLCUM-EOF
           MOVE SPACES TO WS-CUR-CUST-CODE
           MOVE ZEROS TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT
           PERFORM UNTIL WS-PLCUM-EOF = '1'
               READ PLCUM
                   AT END
                       MOVE '1' TO WS-PLCUM-EOF
                   NOT AT END
                       PERFORM 7100-PROC-RPT004
               END-READ
           END-PERFORM
           IF WS-CUR-CUST-CODE NOT = SPACES
               PERFORM 7400-WRITE-RPT004-FTR
           END-IF.
       7000-GEN-R004-EXIT.
           EXIT.
       *================================================================*
       *  7100-PROC-RPT004                                              *
       *  月次取引�E細書レコード�E琁E                                     *
       *================================================================*
       7100-PROC-RPT004 SECTION.
       7100-PROC-R004.
           IF PLCUM-CUST-CODE NOT = WS-CUR-CUST-CODE
               IF WS-CUR-CUST-CODE NOT = SPACES
                   PERFORM 7400-WRITE-RPT004-FTR
               END-IF
               MOVE PLCUM-CUST-CODE TO WS-CUR-CUST-CODE
               PERFORM 7200-WRITE-RPT004-HDR
           END-IF
           PERFORM 7300-WRITE-RPT004-DTL.
       7100-PROC-R004-EXIT.
           EXIT.
       *================================================================*
       *  7200-WRITE-RPT004-HDR                                         *
       *  月次取引�E細書ヘッダ出劁E                                       *
       *================================================================*
       7200-WRITE-RPT004-HDR SECTION.
       7200-WRITE-R004-HDR.
           ADD 1 TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT
           MOVE SPACES TO RPT004WRK-RECORD
           MOVE DC-REC-TYPE-HDR TO RPT004WRK-REC-TYPE
           MOVE DC-RPT004-ID    TO RPT004WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT004WRK-PAGE-NO
           MOVE WS-PROC-DATE    TO RPT004WRK-PRINT-DATA
           MOVE WS-CUR-CUST-CODE TO RPT004WRK-CUST-CODE
           PERFORM 2300-SEARCH-CUSTMST
           MOVE WS-FOUND-CUST-NAME  TO RPT004WRK-PRINT-DATA
           MOVE WS-FOUND-CUST-ADDR1 TO RPT004WRK-PRINT-DATA
           WRITE RPT004WRK-RECORD
           IF WS-RPT004WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT004WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-RPT004-CNT.
       7200-WRITE-R004-HDR-EXIT.
           EXIT.
       *================================================================*
       *  7300-WRITE-RPT004-DTL                                         *
       *  月次取引�E細書明細出劁E                                         *
       *================================================================*
       7300-WRITE-RPT004-DTL SECTION.
       7300-WRITE-R004-DTL.
           IF WS-LINE-CNT >= DC-MAX-LINE-PER-PAGE
               PERFORM 7350-WRITE-RPT004-PAGE
               PERFORM 7200-WRITE-RPT004-HDR
           END-IF
           MOVE SPACES TO RPT004WRK-RECORD
           MOVE DC-REC-TYPE-DTL  TO RPT004WRK-REC-TYPE
           MOVE DC-RPT004-ID     TO RPT004WRK-RPT-ID
           MOVE WS-PAGE-NO       TO RPT004WRK-PAGE-NO
     *----------------------------------------------------------------*
     *  RV-001-002: PLCUM-PROC-MONTH → PLCUM-STK-CODE に修正        *
     *             重複MOVE削除                                        *
     *  RV-001-007: COMPUTE → MOVE に変更                            *
     *----------------------------------------------------------------*
           MOVE PLCUM-STK-CODE        TO RPT004WRK-PRINT-DATA
           MOVE PLCUM-STK-CODE        TO WS-CUR-STK-CODE
           PERFORM 2400-SEARCH-STKMST
           MOVE WS-FOUND-STK-NAME     TO RPT004WRK-PRINT-DATA
           MOVE PLCUM-SELL-AMT        TO RPT004WRK-PRINT-DATA
           MOVE PLCUM-PL-AMT          TO RPT004WRK-PRINT-DATA
           MOVE PLCUM-COMM-AMT        TO RPT004WRK-PRINT-DATA
           MOVE PLCUM-PL-AMT          TO WS-WORK-AMT
           IF WS-WORK-AMT < ZEROS
               MOVE '△' TO RPT004WRK-PRINT-DATA
               COMPUTE RPT004WRK-PRINT-DATA = WS-WORK-AMT * -1
                   ON SIZE ERROR
                       MOVE ZEROS TO RPT004WRK-PRINT-DATA
               END-COMPUTE
           ELSE
               MOVE SPACES TO RPT004WRK-PRINT-DATA
               MOVE WS-WORK-AMT TO RPT004WRK-PRINT-DATA
           END-IF
           WRITE RPT004WRK-RECORD
           IF WS-RPT004WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT004WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-LINE-CNT
           ADD 1 TO WS-RPT004-CNT.
       7300-WRITE-R004-DTL-EXIT.
           EXIT.
       *================================================================*
       *  7350-WRITE-RPT004-PAGE                                        *
       *  月次取引�E細書改ペ�Eジ出劁E                                     *
       *================================================================*
       7350-WRITE-RPT004-PAGE SECTION.
       7350-WRITE-R004-PAGE.
           MOVE SPACES TO RPT004WRK-RECORD
           MOVE DC-REC-TYPE-PAGE TO RPT004WRK-REC-TYPE
           MOVE DC-RPT004-ID     TO RPT004WRK-RPT-ID
           MOVE WS-PAGE-NO       TO RPT004WRK-PAGE-NO
           WRITE RPT004WRK-RECORD
           IF WS-RPT004WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT004WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE ZEROS TO WS-LINE-CNT.
       7350-WRITE-R004-PAGE-EXIT.
           EXIT.
       *================================================================*
       *  7400-WRITE-RPT004-FTR                                         *
       *  月次取引�E細書フッタ出劁E                                       *
       *================================================================*
       7400-WRITE-RPT004-FTR SECTION.
       7400-WRITE-R004-FTR.
           MOVE SPACES TO RPT004WRK-RECORD
           MOVE DC-REC-TYPE-FTR TO RPT004WRK-REC-TYPE
           MOVE DC-RPT004-ID    TO RPT004WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT004WRK-PAGE-NO
           MOVE WS-CUR-CUST-CODE TO RPT004WRK-CUST-CODE
           WRITE RPT004WRK-RECORD
           IF WS-RPT004WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT004WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-RPT004-CNT
           MOVE ZEROS TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT.
       7400-WRITE-R004-FTR-EXIT.
           EXIT.

       *================================================================*
       *  8000-GEN-RPT005                                               *
       *  年間取引報告書生�E処琁E�E��E�年度末フラグ='1'時�Eみ実行！E            *
       *================================================================*
       8000-GEN-RPT005 SECTION.
       8000-GEN-R005.
           MOVE '0'   TO WS-WITHCUMY-EOF
           MOVE SPACES TO WS-CUR-CUST-CODE
           MOVE ZEROS TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT
           PERFORM UNTIL WS-WITHCUMY-EOF = '1'
               READ WITHCUMY
                   AT END
                       MOVE '1' TO WS-WITHCUMY-EOF
                   NOT AT END
                       PERFORM 8100-PROC-RPT005
               END-READ
           END-PERFORM
           IF WS-CUR-CUST-CODE NOT = SPACES
               PERFORM 8400-WRITE-RPT005-FTR
           END-IF.
       8000-GEN-R005-EXIT.
           EXIT.
       *================================================================*
       *  8100-PROC-RPT005                                              *
       *  年間取引報告書レコード�E琁E                                     *
       *================================================================*
       8100-PROC-RPT005 SECTION.
       8100-PROC-R005.
           IF WITHCUMY-CUST-CODE NOT = WS-CUR-CUST-CODE
               IF WS-CUR-CUST-CODE NOT = SPACES
                   PERFORM 8400-WRITE-RPT005-FTR
               END-IF
               MOVE WITHCUMY-CUST-CODE TO WS-CUR-CUST-CODE
               PERFORM 8200-WRITE-RPT005-HDR
           END-IF
           PERFORM 8300-WRITE-RPT005-DTL.
       8100-PROC-R005-EXIT.
           EXIT.
       *================================================================*
       *  8200-WRITE-RPT005-HDR                                         *
       *  年間取引報告書ヘッダ出劁E                                       *
       *================================================================*
       8200-WRITE-RPT005-HDR SECTION.
       8200-WRITE-R005-HDR.
           ADD 1 TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT
           MOVE SPACES TO RPT005WRK-RECORD
           MOVE DC-REC-TYPE-HDR TO RPT005WRK-REC-TYPE
           MOVE DC-RPT005-ID    TO RPT005WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT005WRK-PAGE-NO
           MOVE WS-PROC-DATE    TO RPT005WRK-PRINT-DATA
           MOVE WS-CUR-CUST-CODE TO RPT005WRK-CUST-CODE
           PERFORM 2300-SEARCH-CUSTMST
           MOVE WS-FOUND-CUST-NAME  TO RPT005WRK-PRINT-DATA
           MOVE WS-FOUND-CUST-ADDR1 TO RPT005WRK-PRINT-DATA
           WRITE RPT005WRK-RECORD
           IF WS-RPT005WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT005WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-RPT005-CNT.
       8200-WRITE-R005-HDR-EXIT.
           EXIT.
       *================================================================*
       *  8300-WRITE-RPT005-DTL                                         *
       *  年間取引報告書明細出劁E                                         *
       *================================================================*
       8300-WRITE-RPT005-DTL SECTION.
       8300-WRITE-R005-DTL.
           IF WS-LINE-CNT >= DC-MAX-LINE-PER-PAGE
               PERFORM 8350-WRITE-RPT005-PAGE
               PERFORM 8200-WRITE-RPT005-HDR
           END-IF
           MOVE SPACES TO RPT005WRK-RECORD
           MOVE DC-REC-TYPE-DTL  TO RPT005WRK-REC-TYPE
           MOVE DC-RPT005-ID     TO RPT005WRK-RPT-ID
           MOVE WS-PAGE-NO       TO RPT005WRK-PAGE-NO
     *----------------------------------------------------------------*
     *  RV-001-003: WITHCUMY-CUST-CODE → WITHCUMY-STK-CODE に修正   *
     *             重複MOVE削除                                        *
     *----------------------------------------------------------------*
           MOVE WITHCUMY-STK-CODE       TO RPT005WRK-PRINT-DATA
           MOVE WITHCUMY-STK-CODE       TO WS-CUR-STK-CODE
           PERFORM 2400-SEARCH-STKMST
           MOVE WS-FOUND-STK-NAME       TO RPT005WRK-PRINT-DATA
           MOVE WITHCUMY-YEAR-SELL-AMT  TO RPT005WRK-PRINT-DATA
           MOVE WITHCUMY-YEAR-WITH-TAX     TO RPT005WRK-PRINT-DATA
           COMPUTE WS-WORK-AMT = WITHCUMY-YEAR-SELL-AMT - WITHCUMY-YEAR-WITH-TAX
               ON SIZE ERROR
                   DISPLAY 'SECB050 COMPUTE SIZE ERROR RPT005'
                       UPON CONSOLE
                   MOVE ZEROS TO WS-WORK-AMT
           END-COMPUTE
           IF WS-WORK-AMT < ZEROS
               MOVE '△' TO RPT005WRK-PRINT-DATA
               COMPUTE RPT005WRK-PRINT-DATA = WS-WORK-AMT * -1
                   ON SIZE ERROR
                       MOVE ZEROS TO RPT005WRK-PRINT-DATA
               END-COMPUTE
           ELSE
               MOVE SPACES TO RPT005WRK-PRINT-DATA
               MOVE WS-WORK-AMT TO RPT005WRK-PRINT-DATA
           END-IF
           MOVE WITHCUMY-YEAR-WITH-TAX          TO RPT005WRK-PRINT-DATA
           WRITE RPT005WRK-RECORD
           IF WS-RPT005WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT005WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-LINE-CNT
           ADD 1 TO WS-RPT005-CNT.
       8300-WRITE-R005-DTL-EXIT.
           EXIT.
       *================================================================*
       *  8350-WRITE-RPT005-PAGE                                        *
       *  年間取引報告書改ペ�Eジ出劁E                                     *
       *================================================================*
       8350-WRITE-RPT005-PAGE SECTION.
       8350-WRITE-R005-PAGE.
           MOVE SPACES TO RPT005WRK-RECORD
           MOVE DC-REC-TYPE-PAGE TO RPT005WRK-REC-TYPE
           MOVE DC-RPT005-ID     TO RPT005WRK-RPT-ID
           MOVE WS-PAGE-NO       TO RPT005WRK-PAGE-NO
           WRITE RPT005WRK-RECORD
           IF WS-RPT005WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT005WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           MOVE ZEROS TO WS-LINE-CNT.
       8350-WRITE-R005-PAGE-EXIT.
           EXIT.
       *================================================================*
       *  8400-WRITE-RPT005-FTR                                         *
       *  年間取引報告書フッタ出劁E                                       *
       *================================================================*
       8400-WRITE-RPT005-FTR SECTION.
       8400-WRITE-R005-FTR.
           MOVE SPACES TO RPT005WRK-RECORD
           MOVE DC-REC-TYPE-FTR TO RPT005WRK-REC-TYPE
           MOVE DC-RPT005-ID    TO RPT005WRK-RPT-ID
           MOVE WS-PAGE-NO      TO RPT005WRK-PAGE-NO
           MOVE WS-CUR-CUST-CODE TO RPT005WRK-CUST-CODE
           WRITE RPT005WRK-RECORD
           IF WS-RPT005WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT005WRK WRITE ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           END-IF
           ADD 1 TO WS-RPT005-CNT
           MOVE ZEROS TO WS-PAGE-NO
           MOVE ZEROS TO WS-LINE-CNT.
       8400-WRITE-R005-FTR-EXIT.
           EXIT.
       *================================================================*
       *  8500-MERGE-RPTDATA                                            *
       *  帳票チE�E�Eタマ�Eジ処琁E                                           *
       *  吁E�E��E�票ワークファイルをRPTDATAへ統合�E力すめE                     *
       *================================================================*
       8500-MERGE-RPTDATA SECTION.
       8500-MERGE.
           PERFORM 8510-MERGE-RPT001
           IF WS-ABEND-FLG = '0'
               PERFORM 8520-MERGE-RPT002
           END-IF
           IF WS-ABEND-FLG = '0'
               PERFORM 8530-MERGE-RPT003
           END-IF
           IF WS-ABEND-FLG = '0'
               IF WS-MONTH-END-FLG = '1'
                   PERFORM 8540-MERGE-RPT004
               END-IF
           END-IF
           IF WS-ABEND-FLG = '0'
               IF WS-YEAR-END-FLG = '1'
                   PERFORM 8550-MERGE-RPT005
               END-IF
           END-IF.
       8500-MERGE-EXIT.
           EXIT.
       *================================================================*
       *  8510-MERGE-RPT001                                             *
       *  取引報告書ワークファイルをRPTDATAへ転訁E                        *
       *================================================================*
       8510-MERGE-RPT001 SECTION.
       8510-MERGE-R001.
*          RV-004-001: CLOSE→OPEN INPUTで再オープン
*          【理由】1000-INIT-PROCESSでOPEN OUTPUTしたままREADするとFILE STATUS='47'エラー
*          【根拠】SEC-BAT-PD-005 第3章3.5節「RPT001WRK 再オープン（INPUT）」
           CLOSE RPT001WRK
           OPEN INPUT RPT001WRK
           IF WS-RPT001WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT001WRK REOPEN ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           ELSE
               MOVE '0' TO WS-RPT001WRK-EOF
               PERFORM UNTIL WS-RPT001WRK-EOF = '1'
                   READ RPT001WRK
                       AT END
                           MOVE '1' TO WS-RPT001WRK-EOF
                       NOT AT END
                           MOVE RPT001WRK-RECORD TO RPTDATA-RECORD
                           WRITE RPTDATA-RECORD
                           IF WS-RPTDATA-STATUS NOT = DC-STATUS-NORMAL
                               DISPLAY 'SECB050 RPTDATA WRITE ERROR'
                                   UPON CONSOLE
                               PERFORM 9400-FILE-ERROR
                               MOVE '1' TO WS-RPT001WRK-EOF
                           END-IF
                   END-READ
               END-PERFORM
           END-IF.
       8510-MERGE-R001-EXIT.
           EXIT.
       *================================================================*
       *  8520-MERGE-RPT002                                             *
       *  残高報告書ワークファイルをRPTDATAへ転訁E                        *
       *================================================================*
       8520-MERGE-RPT002 SECTION.
       8520-MERGE-R002.
*          RV-004-001: CLOSE→OPEN INPUTで再オープン
*          【理由】1000-INIT-PROCESSでOPEN OUTPUTしたままREADするとFILE STATUS='47'エラー
*          【根拠】SEC-BAT-PD-005 第3章3.5節「RPT002WRK 再オープン（INPUT）」
           CLOSE RPT002WRK
           OPEN INPUT RPT002WRK
           IF WS-RPT002WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT002WRK REOPEN ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           ELSE
               MOVE '0' TO WS-RPT002WRK-EOF
               PERFORM UNTIL WS-RPT002WRK-EOF = '1'
                   READ RPT002WRK
                       AT END
                           MOVE '1' TO WS-RPT002WRK-EOF
                       NOT AT END
                           MOVE RPT002WRK-RECORD TO RPTDATA-RECORD
                           WRITE RPTDATA-RECORD
                           IF WS-RPTDATA-STATUS NOT = DC-STATUS-NORMAL
                               DISPLAY 'SECB050 RPTDATA WRITE ERROR'
                                   UPON CONSOLE
                               PERFORM 9400-FILE-ERROR
                               MOVE '1' TO WS-RPT002WRK-EOF
                           END-IF
                   END-READ
               END-PERFORM
           END-IF.
       8520-MERGE-R002-EXIT.
           EXIT.
       *================================================================*
       *  8530-MERGE-RPT003                                             *
       *  損益計算書ワークファイルをRPTDATAへ転訁E                        *
       *================================================================*
       8530-MERGE-RPT003 SECTION.
       8530-MERGE-R003.
*          RV-004-001: CLOSE→OPEN INPUTで再オープン
*          【理由】1000-INIT-PROCESSでOPEN OUTPUTしたままREADするとFILE STATUS='47'エラー
*          【根拠】SEC-BAT-PD-005 第3章3.5節「RPT003WRK 再オープン（INPUT）」
           CLOSE RPT003WRK
           OPEN INPUT RPT003WRK
           IF WS-RPT003WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT003WRK REOPEN ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           ELSE
               MOVE '0' TO WS-RPT003WRK-EOF
               PERFORM UNTIL WS-RPT003WRK-EOF = '1'
                   READ RPT003WRK
                       AT END
                           MOVE '1' TO WS-RPT003WRK-EOF
                       NOT AT END
                           MOVE RPT003WRK-RECORD TO RPTDATA-RECORD
                           WRITE RPTDATA-RECORD
                           IF WS-RPTDATA-STATUS NOT = DC-STATUS-NORMAL
                               DISPLAY 'SECB050 RPTDATA WRITE ERROR'
                                   UPON CONSOLE
                               PERFORM 9400-FILE-ERROR
                               MOVE '1' TO WS-RPT003WRK-EOF
                           END-IF
                   END-READ
               END-PERFORM
           END-IF.
       8530-MERGE-R003-EXIT.
           EXIT.
       *================================================================*
       *  8540-MERGE-RPT004                                             *
       *  月次取引�E細書ワークファイルをRPTDATAへ転訁E                    *
       *================================================================*
       8540-MERGE-RPT004 SECTION.
       8540-MERGE-R004.
*          RV-004-001: CLOSE→OPEN INPUTで再オープン
*          【理由】1000-INIT-PROCESSでOPEN OUTPUTしたままREADするとFILE STATUS='47'エラー
*          【根拠】SEC-BAT-PD-005 第3章3.5節「RPT004WRK 再オープン（INPUT）」
           CLOSE RPT004WRK
           OPEN INPUT RPT004WRK
           IF WS-RPT004WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT004WRK REOPEN ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           ELSE
               MOVE '0' TO WS-RPT004WRK-EOF
               PERFORM UNTIL WS-RPT004WRK-EOF = '1'
                   READ RPT004WRK
                       AT END
                           MOVE '1' TO WS-RPT004WRK-EOF
                       NOT AT END
                           MOVE RPT004WRK-RECORD TO RPTDATA-RECORD
                           WRITE RPTDATA-RECORD
                           IF WS-RPTDATA-STATUS NOT = DC-STATUS-NORMAL
                               DISPLAY 'SECB050 RPTDATA WRITE ERROR'
                                   UPON CONSOLE
                               PERFORM 9400-FILE-ERROR
                               MOVE '1' TO WS-RPT004WRK-EOF
                           END-IF
                   END-READ
               END-PERFORM
           END-IF.
       8540-MERGE-R004-EXIT.
           EXIT.
       *================================================================*
       *  8550-MERGE-RPT005                                             *
       *  年間取引報告書ワークファイルをRPTDATAへ転訁E                    *
       *================================================================*
       8550-MERGE-RPT005 SECTION.
       8550-MERGE-R005.
*          RV-004-001: CLOSE→OPEN INPUTで再オープン
*          【理由】1000-INIT-PROCESSでOPEN OUTPUTしたままREADするとFILE STATUS='47'エラー
*          【根拠】SEC-BAT-PD-005 第3章3.5節「RPT005WRK 再オープン（INPUT）」
           CLOSE RPT005WRK
           OPEN INPUT RPT005WRK
           IF WS-RPT005WRK-STATUS NOT = DC-STATUS-NORMAL
               DISPLAY 'SECB050 RPT005WRK REOPEN ERROR' UPON CONSOLE
               PERFORM 9400-FILE-ERROR
           ELSE
               MOVE '0' TO WS-RPT005WRK-EOF
               PERFORM UNTIL WS-RPT005WRK-EOF = '1'
                   READ RPT005WRK
                       AT END
                           MOVE '1' TO WS-RPT005WRK-EOF
                       NOT AT END
                           MOVE RPT005WRK-RECORD TO RPTDATA-RECORD
                           WRITE RPTDATA-RECORD
                           IF WS-RPTDATA-STATUS NOT = DC-STATUS-NORMAL
                               DISPLAY 'SECB050 RPTDATA WRITE ERROR'
                                   UPON CONSOLE
                               PERFORM 9400-FILE-ERROR
                               MOVE '1' TO WS-RPT005WRK-EOF
                           END-IF
                   END-READ
               END-PERFORM
           END-IF.
       8550-MERGE-R005-EXIT.
           EXIT.
       *================================================================*
       *  9000-WRITE-RESULT-LOG                                         *
       *  処琁E�E��E�果ログ出劁E                                              *
       *================================================================*
       9000-WRITE-RESULT-LOG SECTION.
       9000-WRITE-LOG.
           MOVE FUNCTION CURRENT-DATE(9:6) TO WS-LOG-END-TIME
           MOVE WS-RPT001-CNT TO WS-LOG-RPT001
           MOVE WS-RPT002-CNT TO WS-LOG-RPT002
           MOVE WS-RPT003-CNT TO WS-LOG-RPT003
           MOVE WS-RPT004-CNT TO WS-LOG-RPT004
           MOVE WS-RPT005-CNT TO WS-LOG-RPT005
           MOVE WS-ERR-CNT    TO WS-LOG-ERR-CNT
           MOVE WS-WARN-CNT   TO WS-LOG-WARN-CNT
           STRING 'SECB050 PROC-DATE=' WS-PROC-DATE
                  ' START=' WS-LOG-START-TIME
                  ' END='   WS-LOG-END-TIME
               DELIMITED SIZE INTO WS-LOG-LINE
           WRITE NBAT050L-RECORD FROM WS-LOG-LINE
           STRING 'SECB050 RPT001=' WS-LOG-RPT001
                  ' RPT002=' WS-LOG-RPT002
                  ' RPT003=' WS-LOG-RPT003
               DELIMITED SIZE INTO WS-LOG-LINE
           WRITE NBAT050L-RECORD FROM WS-LOG-LINE
           STRING 'SECB050 RPT004=' WS-LOG-RPT004
                  ' RPT005=' WS-LOG-RPT005
                  ' ERR='    WS-LOG-ERR-CNT
                  ' WARN='   WS-LOG-WARN-CNT
               DELIMITED SIZE INTO WS-LOG-LINE
           WRITE NBAT050L-RECORD FROM WS-LOG-LINE
           DISPLAY 'SECB050 PROC-DATE=' WS-PROC-DATE
                   ' RPT001=' WS-LOG-RPT001
                   ' RPT002=' WS-LOG-RPT002
                   ' RPT003=' WS-LOG-RPT003
               UPON CONSOLE
           DISPLAY 'SECB050 RPT004=' WS-LOG-RPT004
                   ' RPT005=' WS-LOG-RPT005
                   ' ERR='    WS-LOG-ERR-CNT
                   ' WARN='   WS-LOG-WARN-CNT
               UPON CONSOLE.
       9000-WRITE-LOG-EXIT.
           EXIT.
       *================================================================*
       *  9100-CLOSE-FILES                                              *
       *  ファイルクローズ処琁E                                          *
       *================================================================*
       9100-CLOSE-FILES SECTION.
       9100-CLOSE.
           CLOSE YAKJIN
                 CUSTBAL
                 PLREAL
                 PLEVAL
                 COMREAL
                 TAXREAL
                 PLCUM
                 WITHCUMY
                 CUSTMST
                 STKMST
                 NBATPRM
                 RPTDATA
                 RPTERR
                 NBAT050L
                 RPT001WRK
                 RPT002WRK
                 RPT003WRK
                 RPT004WRK
                 RPT005WRK.
       9100-CLOSE-EXIT.
           EXIT.
       *================================================================*
       *  9200-END-PROCESS                                              *
       *  正常終亁E�E�E琁E                                                  *
       *================================================================*
       9200-END-PROCESS SECTION.
       9200-END.
           DISPLAY 'SECB050 NORMAL END' UPON CONSOLE
           MOVE ZEROS TO RETURN-CODE.
       9200-END-EXIT.
           EXIT.
       *================================================================*
       *  9300-WARN-PROCESS                                             *
       *  警告終亁E�E�E琁E                                                  *
       *================================================================*
       9300-WARN-PROCESS SECTION.
       9300-WARN.
           DISPLAY 'SECB050 WARNING END WARN-CNT='
               WS-WARN-CNT UPON CONSOLE
           MOVE 4 TO RETURN-CODE.
       9300-WARN-EXIT.
           EXIT.
       *================================================================*
       *  9400-FILE-ERROR                                               *
       *  ファイルエラー処琁E                                            *
       *================================================================*
       9400-FILE-ERROR SECTION.
       9400-FILE-ERR.
           MOVE '1' TO WS-ABEND-FLG
           ADD 1 TO WS-ERR-CNT.
       9400-FILE-ERR-EXIT.
           EXIT.
       *================================================================*
       *  9700-ERROR-PROCESS                                            *
       *  エラー終了処理（エラー件数1〜100件）                          *
       *================================================================*
       9700-ERROR-PROCESS SECTION.
       9700-ERROR.
     *----------------------------------------------------------------*
     *  RV-002-002: エラー件数1〜100件 RC=8                          *
     *----------------------------------------------------------------*
           DISPLAY 'SECB050 ERROR END ERR-CNT=' WS-ERR-CNT UPON CONSOLE
           MOVE 8 TO RETURN-CODE.
       9700-ERROR-EXIT.
           EXIT.
       *================================================================*
       *  9800-FATAL-PROCESS                                            *
       *  致命的エラー終了処理（エラー件数100件超）                    *
       *================================================================*
       9800-FATAL-PROCESS SECTION.
       9800-FATAL.
     *----------------------------------------------------------------*
     *  RV-002-002: エラー件数100件超 RC=12                          *
     *----------------------------------------------------------------*
           DISPLAY 'SECB050 FATAL END ERR-CNT=' WS-ERR-CNT UPON CONSOLE
           MOVE 12 TO RETURN-CODE.
       9800-FATAL-EXIT.
           EXIT.
       *================================================================*
       *  9900-ABEND-PROCESS                                            *
       *  異常終了処理                                                  *
       *================================================================*
       9900-ABEND-PROCESS SECTION.
       9900-ABEND.
     *----------------------------------------------------------------*
     *  RV-001-004/RV-002-001: ABEND時 RC=16 に修正                  *
     *----------------------------------------------------------------*
           DISPLAY 'SECB050 ABEND ERR-CNT=' WS-ERR-CNT UPON CONSOLE
           MOVE 16 TO RETURN-CODE.
       9900-ABEND-EXIT.
           EXIT.
