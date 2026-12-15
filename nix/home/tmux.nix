# tmux do Home Manager quản lý (~/.config/tmux/tmux.conf). Plugin lấy từ nixpkgs
# (ghim theo flake.lock), không dùng TPM nữa.
#
# Plugin được nạp ở CUỐI file, giống `run tpm` trước đây: tmux-continuum chèn hook
# tự lưu vào status-right, nên status-right phải được đặt xong trước khi nó chạy.
# Vì vậy không dùng `programs.tmux.plugins` (Home Manager nạp plugin trước extraConfig).
{ pkgs, lib, ... }:
let
  plugins = with pkgs.tmuxPlugins; [
    sensible
    resurrect
    continuum
    cpu
    tmux-fzf
  ];
in
{
  programs.tmux = {
    enable = true;

    # Các giá trị dưới đây Home Manager luôn ghi ra; đặt cho khớp hành vi cũ.
    terminal = "tmux-256color"; # mặc định của tmux (Home Manager mặc định là "screen")
    prefix = "C-s";
    baseIndex = 1; # áp dụng cho cả window và pane
    escapeTime = 50;
    mouse = true;
    keyMode = "vi";
    clock24 = true;
    focusEvents = true; # trước đây do tmux-sensible bật
    historyLimit = 50000; # trước đây do tmux-sensible đặt
    aggressiveResize = true; # trước đây do tmux-sensible bật

    extraConfig =
      builtins.readFile ./tmux/tmux.conf
      + ''

        # ------------------------------------------------------------- plugins
        ${lib.concatMapStringsSep "\n" (p: "run-shell ${p.rtp}") plugins}
      '';
  };
}
