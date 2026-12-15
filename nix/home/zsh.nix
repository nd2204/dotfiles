# Cấu hình zsh, dùng chung Mac + Linux.
#
# Home Manager sinh ra ~/.zshenv, ~/.config/zsh/{.zshenv,.zprofile,.zshrc}.
# Đừng sửa các file đó trực tiếp: sửa ở đây (hoặc trong ./zsh/*.zsh) rồi switch.
# Hàm tự viết và prompt nằm trong ./zsh/, được nạp nguyên văn vào .zshrc.
{
  config,
  pkgs,
  lib,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  home = config.home.homeDirectory;
  fnmDir = "${config.xdg.dataHome}/fnm";
in
{
  # Đặt XDG_CONFIG_HOME/XDG_DATA_HOME/XDG_STATE_HOME/XDG_CACHE_HOME (giá trị mặc định).
  xdg.enable = true;

  home.packages = with pkgs; [
    fnm # thay cho nvm
    zsh-completions
  ];

  home.sessionVariables = {
    EDITOR = "nvim";
    BROWSER = if isDarwin then "open" else "xdg-open";
    DOTFILES = "${home}/dotfiles";
    # Cố định chỗ fnm cài node; trên macOS fnm mặc định dùng ~/Library/Application Support.
    FNM_DIR = fnmDir;
    # Prompt tự hiện tên virtualenv (xem zsh/prompt.zsh).
    VIRTUAL_ENV_DISABLE_PROMPT = "1";
  };

  # home.sessionPath được thêm vào ĐẦU PATH, trước các profile của Nix.
  # Homebrew và Xcode đặt ở darwin/configuration.nix (environment.systemPath), sau Nix.
  home.sessionPath = [
    # node mặc định của fnm, để cả shell không tương tác (nvim, script, `zsh -c`) cũng có node.
    "${fnmDir}/aliases/default/bin"
    "${home}/.local/bin"
    "${home}/dotfiles/bin"
    "${home}/.cargo/bin"
    "${home}/.local/opt/go/bin"
    "${home}/go/bin"
    "${home}/.pub-cache/bin"
  ]
  ++ lib.optionals isDarwin [
    # Bản keg-only của Homebrew, cố ý đè lên bản của macOS.
    "/opt/homebrew/opt/libpq/bin"
    "/opt/homebrew/opt/gnu-getopt/bin"
    "${home}/.orbstack/bin"
  ];

  programs.zsh = {
    enable = true;
    dotDir = "${config.xdg.configHome}/zsh";
    autocd = true;

    # Trên Ubuntu/Debian, /etc/zsh/zshrc tự gọi compinit nếu biến này chưa đặt.
    envExtra = ''
      skip_global_compinit=1
    '';

    history = {
      path = "${config.xdg.stateHome}/zsh/history";
      size = 50000;
      save = 50000;
      share = true;
      extended = true;
      ignoreDups = true;
      ignoreSpace = true;
      expireDuplicatesFirst = true;
    };

    setOptions = [
      "AUTO_PUSHD"
      "PUSHD_IGNORE_DUPS"
      "PUSHD_SILENT"
      "INTERACTIVE_COMMENTS"
      "CORRECT" # chỉ hỏi sửa tên lệnh, không hỏi sửa tham số
      "COMPLETE_IN_WORD"
      "ALWAYS_TO_END"
    ];

    # compinit chỉ kiểm tra lại fpath mỗi 24 giờ; các lần khác dùng thẳng file dump.
    completionInit = ''
      autoload -Uz compinit
      _zcompdump="${config.xdg.cacheHome}/zsh/zcompdump-$ZSH_VERSION"
      [[ -d ''${_zcompdump:h} ]] || mkdir -p ''${_zcompdump:h}
      _zcompdump_fresh=( $_zcompdump(N.mh-24) )
      if (( $#_zcompdump_fresh )); then
        compinit -C -d $_zcompdump
      else
        compinit -d $_zcompdump
      fi
      unset _zcompdump _zcompdump_fresh
    '';

    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    plugins = [
      {
        name = "zsh-vi-mode";
        src = pkgs.zsh-vi-mode;
        file = "share/zsh-vi-mode/zsh-vi-mode.plugin.zsh";
      }
    ];

    shellAliases = {
      nv = "nvim";
      vi = "nvim";
      v = "nvim";
      lg = "lazygit";
      m = "melos run";
      python = "python3";
      wclaude = ''CLAUDE_CONFIG_DIR="$HOME/.claude-work" claude'';

      t = "tmux";
      ta = "tmux attach";
      td = "tmux detach";
      trs = "tmux rename-session";
      trw = "tmux rename-window";

      l = "eza --color=never --icons -F --sort type";
      ls = "eza --color=never --icons -F --sort type";
      la = "eza --color=never --icons -F --sort type -la";
      las = "eza --color=never --icons -F --sort type -la --git";
      lss = "eza --color=never --icons -F --sort type --git";
      tree = "eza --color=never --icons -F --sort type --tree -L 2";
    };

    initContent = lib.mkMerge [
      # Trước khi nạp plugin: zsh-vi-mode khởi tạo ngay lúc source (không đợi prompt đầu tiên),
      # nhờ vậy phím của fzf (nạp sau, order 910) không bị vi-mode ghi đè.
      (lib.mkOrder 540 ''
        ZVM_INIT_MODE=sourcing
      '')

      # Trước compinit (570): thêm completion của Homebrew và OrbStack vào fpath.
      (lib.mkIf isDarwin (
        lib.mkOrder 550 ''
          fpath+=(/opt/homebrew/share/zsh/site-functions ${home}/.orbstack/shell/completions/zsh)
        ''
      ))

      (lib.mkOrder 1000 ''
        # Completion (thay cho lib/completion.zsh của oh-my-zsh)
        zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' 'r:|=*' 'l:|=* r:|=*'
        zstyle ':completion:*:*:*:*:*' menu select
        zstyle ':completion:*' list-colors '''
        zstyle ':completion:*' special-dirs true
        zstyle ':completion:*' use-cache yes
        zstyle ':completion:*' cache-path "${config.xdg.cacheHome}/zsh/zcompcache"

        # Dán URL có ? & * mà không bị glob
        autoload -Uz bracketed-paste-magic url-quote-magic
        zle -N bracketed-paste bracketed-paste-magic
        zle -N self-insert url-quote-magic

        # node: tự đổi phiên bản theo .nvmrc / .node-version khi cd
        eval "$(fnm env --use-on-cd --version-file-strategy=recursive --shell zsh)"

        ${builtins.readFile ./zsh/prompt.zsh}
        ${builtins.readFile ./zsh/functions.zsh}
      '')
    ];
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
    defaultOptions = [
      "--preview-window=border-sharp"
      "--height 50%"
      "--layout=reverse"
      "--border horizontal"
      "--info=right"
      "--no-scrollbar"
    ];
    colors = {
      fg = "black";
      "fg+" = "white";
      bg = "-1";
      "bg+" = "grey";
      hl = "green";
      "hl+" = "green";
      border = "grey";
      header = "blue";
      gutter = "-1";
      spinner = "blue";
      info = "white";
      pointer = "cyan";
      marker = "red";
      prompt = "green";
    };
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  # Alias ls/l/la/... tự định nghĩa ở trên, không dùng alias mặc định của module.
  programs.eza = {
    enable = true;
    enableZshIntegration = false;
  };
}
