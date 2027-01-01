#!/bin/bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

# __PROGRESS_CLIENT__

debug=false

# Finderの現在のフォルダパスを取得
output_dir=$(osascript <<EOF
tell application "Finder"
  set thePath to (POSIX path of (target of front window as alias))
end tell
EOF
)

# Debug diralog
if $debug ;  then
  osascript <<EOF
display dialog "出力ディレクトリ:${output_dir}" buttons {"OK"} default button "OK"
EOF
fi

#------------------------------
# p7zip コマンド対応の処理
#------------------------------
# 圧縮オプションの準備（p7zipが使えるか確認）
# 7zコマンドの存在確認とパス取得
sevenzip=""
if [ -x "/opt/homebrew/bin/7zz" ]; then
  sevenzip="/opt/homebrew/bin/7zz"
elif [ -x "/usr/local/bin/7zz" ]; then
  sevenzip="/usr/local/bin/7zz"
elif [ -x "/opt/homebrew/bin/7z" ]; then
  sevenzip="/opt/homebrew/bin/7z"
elif [ -x "/usr/local/bin/7z" ]; then
  sevenzip="/usr/local/bin/7z"
fi

# 圧縮選択肢
zip_options=("通常ZIP（パスワードなし）" "暗号化ZIP（パスワード付き）")
if [ -n "$sevenzip" ]; then
  zip_options=("通常ZIP（7z, パスワードなし）" "暗号化ZIP（7z, パスワード付き）")
  zip_options+=("通常7zip（7z, パスワードなし）" "暗号化7zip（7z, パスワード付き）")
fi

osascript_list=$(printf '"%s", ' "${zip_options[@]}")
osascript_list=${osascript_list%, }

choice=$(osascript <<EOF
set options to {${osascript_list}}
choose from list options with prompt "圧縮方法を選んでください：" default items {"通常ZIP（パスワードなし）"} without multiple selections allowed
EOF
)
# キャンセル処理
if [[ "$choice" == "false" || "$choice" == "" ]]; then
  echo "キャンセルされました"
  exit 0
fi
# END of p7zip コマンド対応の処理
#------------------------------


# 選択されたファイルの一覧、空・不可視文字要素は削除
files=()
for arg in "$@"; do
  if [ -e "$arg" ]; then
    files+=("$arg")
  fi
done

# Debug diralog
if $debug ;  then
  file_list=$(printf "%s\n" "${files[@]}")
  osascript <<EOF
display dialog "ファイルリスト(引数):${file_list}" buttons {"OK"} default button "OK"
EOF
fi

# 入力チェック：ファイルリストが空ならエラー
if [ ${#files[@]} -eq 0 ]; then
  osascript -e 'display dialog "ファイルが選択されていません。" buttons {"OK"}'
  exit 1
fi

# カレントディレクトリを出力ディレクトリにセット
cd "$output_dir" || exit 1

# ファイル：ファイルパスをカレントからの相対パスにする
relative_files=()
for f in "${files[@]}"; do
  rel_path=${f#"${output_dir%/}/"}
  if [[ "$rel_path" == /* ]]; then
    rel_path=$(python3 -c 'import os, sys; print(os.path.relpath(sys.argv[1]))' "$f") || exit 1
  fi
  rel_path=${rel_path%/}
  if [ -e "$rel_path" ]; then
    relative_files+=("$rel_path")
  else
    echo "スキップ: $rel_path は見つかりません"
  fi
done

# Debug diralog
if $debug ;  then
  file_list=$(printf "%s\n" "${relative_files[@]}")
  osascript <<EOF
display dialog "ファイルリスト(相対パス):${file_list}" buttons {"OK"} default button "OK"
EOF
fi

# 出力ZIPファイル名をユーザーに入力させる
zip_name=""
if [ ${#files[@]} -eq 1 ] && [ -d "${files[0]}" ]; then
  # 入力が1つだけのディレクトリなら、その名前をデフォルトに
  base_name=$(basename "${files[0]}")
  zip_name=$(osascript <<EOF
display dialog "ZIPファイル名を入力してください（拡張子は不要）:" default answer "${base_name}" buttons {"OK"} default button "OK"
text returned of result
EOF
)
elif [ ${#files[@]} -gt 1 ]; then
  # 複数のファイル/ディレクトリが選択された場合は、空のデフォルト名
  zip_name=$(osascript <<EOF
display dialog "ZIPファイル名を入力してください（拡張子は不要）:" default answer "" buttons {"OK"} default button "OK"
text returned of result
EOF
)
fi

# ZIPファイル名に拡張子をつける
if [ -n "$zip_name" ]; then
  output="$output_dir/${zip_name}.zip"
else
  # 入力が1ファイルかつファイル名指定なし → タイムスタンプ付きにフォールバック
  timestamp=$(date +%Y%m%d_%H%M%S)
  output="$output_dir/Archive_$timestamp.zip"
fi


#------------------------------
# main処理：圧縮処理
#------------------------------
# パスワードが必要な選択肢か？
if [[ "$choice" == *"パスワード付き"* ]]; then
  password=$(osascript <<EOF
display dialog "パスワードを入力してください：" default answer "" with hidden answer
text returned of result
EOF
  ) || exit 0
  [ -n "$password" ] || exit 0
fi

# 出力ファイル名に応じて拡張子を変える
if [[ "$choice" == *"7zip"* ]]; then
  output="${output%.*}.7z"
else
  output="${output%.*}.zip"
fi


# One archive operation. A pseudo-terminal keeps per-file messages unbuffered.
compress_archive() {
  local cmd
  if [ -n "$sevenzip" ]; then
    cmd=("$sevenzip" a -bb1 -bsp0)
    if [[ "$choice" == *7zip* ]]; then
      cmd+=(-t7z)
      [ -z "$password" ] || cmd+=("-p$password" -mhe=on)
    else
      cmd+=(-tzip)
      [ -z "$password" ] || cmd+=("-p$password" -mem=ZipCrypto)
    fi
    cmd+=(-- "$output")
  else
    cmd=(/usr/bin/zip -r)
    [ -z "$password" ] || cmd+=(-e)
    cmd+=("$output" --)
  fi

  ZIP_PASSWORD="$password" /usr/bin/expect -f - "${cmd[@]}" "${relative_files[@]}" <<'TCL'
set timeout -1
log_user 0
set secret $env(ZIP_PASSWORD)
unset env(ZIP_PASSWORD)
spawn -noecho {*}$argv
expect {
    -re {(^|[\r\n])(Enter password:|Verify password:)} {
        send -- "$secret\r"
        exp_continue
    }
    -re {(^|[\r\n]) *(adding: |updating: |\+ |U )([^\r\n]+)} {
        set path $expect_out(3,string)
        regsub { \((deflated|stored) [0-9]+%\)$} $path {} path
        puts stdout $path
        flush stdout
        exp_continue
    }
    eof
}
set result [wait]
if {[lindex $result 2] != 0 || [llength $result] > 4} {exit 1}
exit [lindex $result 3]
TCL
}

progress_start FinderZIP
i=0
for f in "${relative_files[@]}"; do
  progress add "$((++i))" "$f"
done
if [ -z "$sevenzip" ] || [ "$i" -eq 1 ]; then progress run 1; fi
compress_archive | while IFS= read -r current; do
  progress archive "" "$current"
done
rc=${PIPESTATUS[0]}
if [ "$rc" -ne 0 ] || [ ! -f "$output" ]; then
  progress abort
  osascript -e 'display dialog "ZIPファイルの作成に失敗しました。" buttons {"OK"}'
  exit 1
fi
progress end
