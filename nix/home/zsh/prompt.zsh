# Prompt kiểu haru: [HH:MM:SS] (venv) user:thư_mục git:(nhánh*) $
# Dấu * khi có thay đổi trên file đã track (bỏ qua file chưa track).

_prompt_git_update() {
  _prompt_git=
  local out
  out=$(command git status --porcelain=v2 --branch --untracked-files=no 2>/dev/null) || return

  local line branch oid dirty
  for line in "${(@f)out}"; do
    case $line in
      '# branch.head '*) branch=${line#\# branch.head } ;;
      '# branch.oid '*)  oid=${line#\# branch.oid } ;;
      '#'*) ;;
      ?*) dirty='*'; break ;;
    esac
  done
  [[ $branch == '(detached)' ]] && branch=${oid[1,7]}
  _prompt_git=" %F{yellow}git:(${branch//\%/%%}${dirty})%f"
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd _prompt_git_update

setopt PROMPT_SUBST
PROMPT='[%*] ${VIRTUAL_ENV:+(${VIRTUAL_ENV:t}) }%F{cyan}%n%f:%F{green}%c%f${_prompt_git} %(!.#.$) '
