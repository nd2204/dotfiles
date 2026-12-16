# Dùng chung cho macOS (qua nix-darwin) và Linux (Home Manager standalone).
#
# Không đặt `nixpkgs.*` ở file này: trên macOS `home-manager.useGlobalPkgs = true`
# sẽ báo lỗi nếu có. `allowUnfree` đã đặt ở darwin/configuration.nix và flake.nix.
#
# Toàn bộ dotfiles do Home Manager quản lý (không còn dùng GNU stow), trừ
# ~/.config/nvim là một repo git riêng. Chưa bật programs.git để Home Manager không
# ghi đè ~/.gitconfig đang có (xem README, "Bước tiếp theo").
{ pkgs, lib, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
in
{
  imports = [
    ./zsh.nix
    ./tmux.nix
    ./ghostty.nix
    ./programs.nix
    ./omniwm.nix
  ];

  home.stateVersion = "26.11"; # giữ nguyên giá trị này kể cả khi nâng nixpkgs

  home.packages =
    with pkgs;
    [
      # Shell và tiện ích dòng lệnh
      # (bat, btop, lazygit, tmux được cài qua programs.* ở programs.nix, tmux.nix)
      cloc
      cmatrix
      dos2unix
      fd
      fzf
      glow
      inetutils
      minisign
      nmap
      pipes # brew: pipes-sh
      ripgrep
      viu
      yazi
      herdr
      posting

      # Git
      git
      gh
      glab
      git-cliff
      delta # brew: git-delta
      gitflow # brew: git-flow
      lazydocker

      # Build / C, C++
      clang-tools # brew: clang-format (gói này có clang-format)

      # Ngôn ngữ, runtime và trình quản lý gói
      gradle
      pipx
      poetry
      uv

      # Media và tài liệu
      ffmpeg
      imagemagick
      pandoc
      plantuml

      # Dịch vụ / cloud CLI
      railway
    ]
    ++ lib.optionals isDarwin [
      switchaudio-osx
    ]
    ++ lib.optionals isLinux [
      # Gói chỉ dùng trên Linux đặt ở đây.
    ];
}
