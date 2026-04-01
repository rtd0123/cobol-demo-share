# -*- coding: utf-8 -*-
"""
NBATPRM.datファイル生成スクリプト
80バイト固定長のパラメータファイルを生成する
"""
import sys

# Windows PowerShellエンコード対応
if sys.platform == 'win32':
    sys.stdout.reconfigure(encoding='utf-8')

def create_line(content, length=80):
    """指定された長さの行を作成（不足分はスペースで埋める）"""
    if len(content) > length:
        raise ValueError(f"コンテンツが{length}バイトを超えています: {len(content)}バイト")
    return content + ' ' * (length - len(content))

def create_nbatprm():
    """NBATPRM.datファイルを生成"""
    lines = [
        create_line('* ========================================================================'),
        create_line('* 夜間バッチパラメータファイル（NBATPRM）'),
        create_line('* 作成日：1997年01月20日'),
        create_line('* 作成者：田中 一郎'),
        create_line('* ========================================================================'),
        create_line('*'),
        create_line('* 【消費税率レコード】'),
        create_line("* 区分='T'、適用開始日（YYYYMMDD）、税率（3桁、単位：%）"),
        create_line('*'),
        create_line('T19890401030'),
        create_line('T19970401050'),
        create_line('*'),
        create_line('* 1989年04月01日〜：消費税率 3.0%（消費税法施行）'),
        create_line('* 1997年04月01日〜：消費税率 5.0%（消費税法改正）'),
        create_line('*'),
        create_line('* ========================================================================'),
    ]
    
    with open('src/NBATPRM.dat', 'w', encoding='utf-8', newline='\n') as f:
        for line in lines:
            f.write(line + '\n')
    
    print(f"✓ src/NBATPRM.dat を生成しました（{len(lines)}行）")

def create_nbatprm_test():
    """NBATPRM_TEST.datファイルを生成"""
    lines = [
        create_line('* ========================================================================'),
        create_line('* 夜間バッチパラメータファイル（NBATPRM）- テスト用'),
        create_line('* 作成日：1997年01月20日'),
        create_line('* 作成者：田中 一郎'),
        create_line('* 備考：将来の税率変更シナリオを含むテストデータ'),
        create_line('* ========================================================================'),
        create_line('*'),
        create_line('* 【消費税率レコード】'),
        create_line("* 区分='T'、適用開始日（YYYYMMDD）、税率（3桁、単位：%）"),
        create_line('*'),
        create_line('T19890401030'),
        create_line('T19970401050'),
        create_line('T20191001100'),
        create_line('*'),
        create_line('* 1989年04月01日〜：消費税率 3.0%（消費税法施行）'),
        create_line('* 1997年04月01日〜：消費税率 5.0%（消費税法改正）'),
        create_line('* 2019年10月01日〜：消費税率 10.0%（将来の税率変更想定）'),
        create_line('*'),
        create_line('* ========================================================================'),
    ]
    
    with open('src/NBATPRM_TEST.dat', 'w', encoding='utf-8', newline='\n') as f:
        for line in lines:
            f.write(line + '\n')
    
    print(f"✓ src/NBATPRM_TEST.dat を生成しました（{len(lines)}行）")

def main():
    """メイン処理"""
    print("="*80)
    print("NBATPRM.datファイル生成")
    print("="*80)
    
    try:
        create_nbatprm()
        create_nbatprm_test()
        print("\n✓ すべてのファイルを生成しました")
        print("\n次のコマンドで検証してください:")
        print("  python verify_nbatprm.py")
    except Exception as e:
        print(f"\n✗ エラーが発生しました: {e}")
        sys.exit(1)

if __name__ == '__main__':
    main()

# Made with Bob
