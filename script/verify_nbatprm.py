# -*- coding: utf-8 -*-
"""
NBATPRM.datファイルのレコード長検証スクリプト
各レコードが80バイト固定長であることを確認する
"""
import sys
import os

# Windows PowerShellエンコード対応
if sys.platform == 'win32':
    sys.stdout.reconfigure(encoding='utf-8')

def verify_file(filepath):
    """ファイルの各行が80バイトであることを検証"""
    print(f"\n{'='*80}")
    print(f"ファイル検証: {filepath}")
    print(f"{'='*80}")
    
    if not os.path.exists(filepath):
        print(f"エラー: ファイルが存在しません: {filepath}")
        return False
    
    file_size = os.path.getsize(filepath)
    print(f"ファイルサイズ: {file_size} バイト")
    
    all_valid = True
    with open(filepath, 'r', encoding='utf-8') as f:
        lines = f.readlines()
    
    print(f"総行数: {len(lines)} 行")
    print(f"\n各行の長さ検証:")
    print(f"{'行番号':<6} {'長さ':<6} {'状態':<8} {'内容（先頭40文字）'}")
    print(f"{'-'*80}")
    
    for i, line in enumerate(lines, 1):
        # 改行文字を除いた長さ
        line_content = line.rstrip('\n\r')
        line_len = len(line_content)
        
        # UTF-8バイト長も確認
        byte_len = len(line_content.encode('utf-8'))
        
        status = "OK" if line_len == 80 else "NG"
        if line_len != 80:
            all_valid = False
        
        # 先頭40文字を表示
        preview = line_content[:40] if len(line_content) > 40 else line_content
        
        print(f"{i:<6} {line_len:<6} {status:<8} {preview}")
    
    print(f"\n{'='*80}")
    if all_valid:
        print("✓ すべてのレコードが80バイト固定長です")
    else:
        print("✗ 80バイトでないレコードがあります")
    print(f"{'='*80}\n")
    
    return all_valid

def main():
    """メイン処理"""
    files = [
        'src/NBATPRM.dat',
        'src/NBATPRM_TEST.dat'
    ]
    
    results = {}
    for filepath in files:
        results[filepath] = verify_file(filepath)
    
    print("\n" + "="*80)
    print("検証結果サマリー")
    print("="*80)
    for filepath, result in results.items():
        status = "✓ OK" if result else "✗ NG"
        print(f"{status} {filepath}")
    print("="*80)

if __name__ == '__main__':
    main()

# Made with Bob
