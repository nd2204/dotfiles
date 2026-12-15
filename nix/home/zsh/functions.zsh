# Hàm tự viết, được nạp nguyên văn vào .zshrc (xem ../zsh.nix).

# Mở tmux nếu đang ở ngoài tmux.
_open_tmux() {
  [[ -z $TMUX ]] && (( $+commands[tmux] )) && tmux
}

# jd: chọn một thư mục trong $HOME bằng fzf, cd vào đó rồi mở tmux.
# Bỏ qua thư mục ẩn và những gì .gitignore loại ra, trừ ~/.config và ~/.local.
jd() {
  local dir
  dir=$(
    {
      fd --type d --max-depth 5 --one-file-system . "$HOME"
      fd --type d --max-depth 4 --one-file-system . "$HOME/.config" "$HOME/.local"
    } 2>/dev/null | fzf +m
  ) || return
  cd "$dir" && _open_tmux
}

# fe: chọn file bằng fzf rồi mở bằng $EDITOR.
fe() {
  local file
  file=$(fzf --preview 'bat --color=always {}') && ${EDITOR:-nvim} "$file"
}

# man có màu (thay cho plugin colored-man-pages của oh-my-zsh).
man() {
  LESS_TERMCAP_mb=$'\e[1;31m' \
  LESS_TERMCAP_md=$'\e[1;31m' \
  LESS_TERMCAP_me=$'\e[0m' \
  LESS_TERMCAP_so=$'\e[01;44;33m' \
  LESS_TERMCAP_se=$'\e[0m' \
  LESS_TERMCAP_us=$'\e[1;32m' \
  LESS_TERMCAP_ue=$'\e[0m' \
  GROFF_NO_SGR=1 \
  command man "$@"
}

# Tiêu đề tab terminal: thư mục hiện tại khi chờ lệnh, tên lệnh khi đang chạy.
if [[ $TERM != dumb ]]; then
  _title_precmd() { print -Pn '\e]2;%15<..<%~%<<\a' }
  _title_preexec() { print -rn -- $'\e]2;'"${(V)${1[(w)1]}}"$'\a' }
  add-zsh-hook precmd _title_precmd
  add-zsh-hook preexec _title_preexec
fi
