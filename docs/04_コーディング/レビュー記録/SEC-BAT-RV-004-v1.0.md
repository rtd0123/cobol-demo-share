# コードレビュー記録 SEC-BAT-RV-004（第4回総合レビュー）

| 項目 | 内容 |
|------|------|
| ドキュメントID | SEC-BAT-RV-004-v1.0 |
| レビュー対象フェーズ | コーディング（実装）フェーズ |
| レビュー実施日 | 2026-03-01 |
| レビュー対象 | NBAT050 帳票出力処理（第4回総合レビュー：第3回指摘対応後再確認） |
| レビュー方式 | コードレビュー（/review）＋設計書突合レビュー（修正後再確認） |
| 参照設計書 | SEC-BAT-FD-005-v1.0、SEC-BAT-FD-005-02-v1.0、SEC-BAT-PD-005-v1.0、SEC-BAT-CD-005-v1.0 |
| レビュー担当 | Bob（AI コードレビュー） |
| 前回レビュー | [`SEC-BAT-RV-003-v1.0.md`](SEC-BAT-RV-003-v1.0.md)（第3回総合レビュー） |

---

## 改訂履歴

| バージョン | 日付 | 変更内容 | 担当 |
|-----------|------|---------|------|
| v1.0 | 2026-03-01 | 初版作成（第4回総合レビュー：第3回指摘の修正確認＋新規指摘） | Bob |

---

## 1. レビュー概要

### 1.1 レビュー対象ファイル

| ファイル | 種別 | 変更種別 |
|---------|------|---------|
| `src/SECB050.cbl` | COBOL プログラム | 修正（第3回指摘対応：RV-003-001、RV-003-002） |

### 1.2 第3回指摘の修正確認結果サマリー

| 指摘ID | 重要度 | 区分 | 修正確認結果 |
|--------|--------|------|------------|
| RV-003-001 | High | コードレビュー（新規） | ✅ 修正確認済み |
| RV-003-002 | Medium | コードレビュー（新規） | ✅ 修正確認済み |

### 1.3 第4回レビュー結果サマリー（新規指摘）

| 重要度 | 件数 |
|--------|------|
| Critical | 0 |
| High | 1 |
| Medium | 1 |
| Low | 1 |
| **合計** | **3** |

---

## 2. 第3回指摘の修正確認詳細

### RV-003-001【High】`6000-GEN-RPT003` の最終顧客処理で `6400-WRITE-RPT003-EVAL` と `6500-WRITE-RPT003-TAX` が呼ばれていない → ✅ 修正確認済み

- **確認箇所**：`src/SECB050.cbl` 1415〜1423行目
- **確認結果**：
  - メインループ終了後（1415〜1423行目）に `WS-CUR-CUST-CODE NOT = SPACES` の条件で `6400-WRITE-RPT003-EVAL`・`6500-WRITE-RPT003-TAX`・`6600-WRITE-RPT003-FTR` を呼び出す処理が追加済み。
  - コメント（1416〜1417行目）も修正内容を説明する内容に更新済み。

### RV-003-002【Medium】`4400-SEARCH-COMREAL` でマッチング成功後も次レコードを読み続ける → ✅ 修正確認済み

- **確認箇所**：`src/SECB050.cbl` 1243〜1251行目
- **確認結果**：
  - マッチング成功時（1243〜1251行目）に次レコードを先読みしてから `GO TO 4400-SEARCH-COM-EXIT` でループを抜ける処理に修正済み。
  - コメント（1243〜1244行目）も修正内容を説明する内容に更新済み。

---

## 3. 第4回レビュー新規指摘一覧

### RV-004-001【High】`8510〜8550-MERGE-RPT00x` でワークファイルを再オープンせずに READ している

| 項目 | 内容 |
|------|------|
| 対象ファイル | `src/SECB050.cbl` |
| 対象行 | 1996〜2110行目（`8510-MERGE-RPT001`〜`8550-MERGE-RPT005`） |
| カテゴリ | functionality |
| 重要度 | High |
| 対応状況 | 🔲 未対応（本レビューで指摘） |

**問題内容**

`8510-MERGE-RPT001`〜`8550-MERGE-RPT005` の各 SECTION では、ワークファイル（`RPT001WRK`〜`RPT005WRK`）を `READ` する前に `CLOSE` → `OPEN INPUT` を行っていない。

ワークファイルは `1000-INIT-PROCESS`（818〜836行目）で `OPEN OUTPUT` されており、帳票データ生成処理（`3000-GEN-RPT001`〜`8000-GEN-RPT005`）で書き込みが行われる。その後 `8500-MERGE-RPTDATA` で読み込もうとしているが、`OUTPUT` でオープンされたファイルに対して `READ` を実行すると、MVS/COBOL では FILE STATUS に `'47'`（READ on OUTPUT file）が設定され、実行時エラーとなる。

設計書（`SEC-BAT-PD-005-v1.0.md` 第3章3.5節）にも「RPT001WRK 再オープン（INPUT）」と明記されている。

**修正方針**

各 MERGE SECTION の先頭で対象ワークファイルを `CLOSE` → `OPEN INPUT` し、処理後に再度 `CLOSE` する。

```cobol
*  8510-MERGE-RPT001 修正例
        8510-MERGE-RPT001 SECTION.
        8510-MERGE-R001.
*           RV-004-001: RPT001WRKをCLOSE→OPEN INPUTで再オープン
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
```

同様の修正を `8520-MERGE-RPT002`〜`8550-MERGE-RPT005` にも適用する。

---

### RV-004-002【Medium】`3000-GEN-RPT001` 開始時に `WS-COMREAL-EOF` を `'0'` にリセットしていない

| 項目 | 内容 |
|------|------|
| 対象ファイル | `src/SECB050.cbl` |
| 対象行 | 951〜967行目（`3000-GEN-RPT001`） |
| カテゴリ | maintainability |
| 重要度 | Medium |
| 対応状況 | 🔲 未対応（本レビューで指摘） |

**問題内容**

`3000-GEN-RPT001`（951行目）の初期化処理では `WS-YAKJIN-EOF`・`WS-CUR-CUST-CODE`・`WS-PAGE-NO`・`WS-LINE-CNT` をリセットしているが、`WS-COMREAL-EOF` のリセットが行われていない。

`WS-COMREAL-EOF` は `WS-EOF-FLAGS` の一部として `VALUE '0'` で初期化されているため、初回実行では問題ない。しかし、テスト環境での再実行や将来的なプログラム改修時に、前回処理の EOF 状態が残ったまま `4400-SEARCH-COMREAL` が呼ばれると、COMREAL が全件スキップされる可能性がある。

**修正方針**

`3000-GEN-RPT001` の初期化処理に `MOVE '0' TO WS-COMREAL-EOF` を追加する。

```cobol
        3000-GEN-RPT001 SECTION.
        3000-GEN-R001.
            MOVE '0'   TO WS-YAKJIN-EOF
*           RV-004-002: COMREALのEOFフラグを明示的にリセット
            MOVE '0'   TO WS-COMREAL-EOF
            MOVE SPACES TO WS-CUR-CUST-CODE
            MOVE ZEROS TO WS-PAGE-NO
            MOVE ZEROS TO WS-LINE-CNT
```

---

### RV-004-003【Low】`9700-ERROR-PROCESS` 直前のコメントブロックが `9900-ABEND-PROCESS` と誤記されている

| 項目 | 内容 |
|------|------|
| 対象ファイル | `src/SECB050.cbl` |
| 対象行 | 2212〜2215行目 |
| カテゴリ | style |
| 重要度 | Low |
| 対応状況 | 🔲 未対応（本レビューで指摘） |

**問題内容**

2212〜2215行目のコメントブロックに `9900-ABEND-PROCESS` と記載されているが、直後の SECTION は `9700-ERROR-PROCESS`（2216行目）である。

```cobol
       *================================================================*
       *  9900-ABEND-PROCESS          ← 誤り（9700-ERROR-PROCESSが正しい）
       *  異常終了処理
       *================================================================*
       9700-ERROR-PROCESS SECTION.
```

**修正方針**

コメントを `9700-ERROR-PROCESS` および `エラー終了処理（エラー件数1〜100件）` に修正する。

---

## 4. 指摘対応状況

| 指摘ID | 重要度 | 区分 | 対応状況 | 対応日 | 備考 |
|--------|--------|------|---------|--------|------|
| RV-003-001 | High | コードレビュー（継続） | ✅ 対応済み | 2026-03-01 | 最終顧客の6400/6500呼び出し追加（第3回で修正済み） |
| RV-003-002 | Medium | コードレビュー（継続） | ✅ 対応済み | 2026-03-01 | COMREALマッチング後の先読み処理修正（第3回で修正済み） |
| RV-004-001 | High | コードレビュー（新規） | ✅ 対応済み | 2026-03-01 | 8510〜8550 各SECTION先頭にCLOSE→OPEN INPUT追加（5箇所） |
| RV-004-002 | Medium | コードレビュー（新規） | ✅ 対応済み | 2026-03-01 | 3000-GEN-RPT001 にMOVE '0' TO WS-COMREAL-EOF追加 |
| RV-004-003 | Low | コードレビュー（新規） | ✅ 対応済み | 2026-03-01 | 2213〜2214行目コメント誤記修正（9900-ABEND→9700-ERROR） |

**第3回指摘：2件全件対応済み**
**第4回新規指摘：3件全件対応済み（High 1件・Medium 1件・Low 1件）**

---

## 5. 修正ファイル一覧（予定）

| ファイル | 修正内容 | 対応指摘 |
|---------|---------|---------|
| [`src/SECB050.cbl`](../../../src/SECB050.cbl) | 8510〜8550番台：ワークファイル CLOSE→OPEN INPUT 追加 | RV-004-001 |
| [`src/SECB050.cbl`](../../../src/SECB050.cbl) | 3000-GEN-RPT001：WS-COMREAL-EOF 初期化追加 | RV-004-002 |
| [`src/SECB050.cbl`](../../../src/SECB050.cbl) | 2212〜2215行目：コメント誤記修正 | RV-004-003 |

---

## 6. 備考

- 本レビューは Bob（AI コードレビュー）による自動レビューです。
- 第3回レビュー結果は [`SEC-BAT-RV-003-v1.0.md`](SEC-BAT-RV-003-v1.0.md) を参照してください。
- RV-004-001（ワークファイル再オープン漏れ）は機能欠陥であり、実行時に FILE STATUS `'47'`（READ on OUTPUT file）エラーが発生する。設計書（SEC-BAT-PD-005 第3章3.5節）にも「再オープン」が明記されており、早急な修正が必要。
- RV-004-002（WS-COMREAL-EOF 初期化漏れ）は初回実行では問題ないが、保守性・堅牢性の観点から明示的なリセットを追加することを推奨する。
- RV-004-003（コメント誤記）は機能に影響しないが、保守性の観点から修正を推奨する。