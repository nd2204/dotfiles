# Dùng chung cho macOS (qua nix-darwin) và Linux (Home Manager standalone).
#
# Không đặt `nixpkgs.*` ở file này: trên macOS `home-manager.useGlobalPkgs = true`
# sẽ báo lỗi nếu có. `allowUnfree` đã đặt ở darwin/configuration.nix và flake.nix.
#
# zsh do Home Manager quản lý (./zsh.nix). Các dotfiles khác (nvim, ghostty, tmux, ...)
# vẫn do GNU stow quản lý. Chưa bật programs.git để Home Manager không ghi đè
# ~/.gitconfig đang có (xem README, "Bước tiếp theo").
{ pkgs, lib, ... }:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
in
{
  imports = [ ./zsh.nix ];

  home.stateVersion = "26.11"; # giữ nguyên giá trị này kể cả khi nâng nixpkgs

  home.packages =
    with pkgs;
    [
      # Shell và tiện ích dòng lệnh
      bat
      btop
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
      stow
      tmux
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
      lazygit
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

  # ------------------------------------------------------------ Cấu hình app
  # Các file dưới đây được link từ /nix/store nên chỉ đọc: sửa ở đây rồi switch
  # (`glow config` sẽ không lưu được).

  xdg.configFile."glow/glow.yml".source = (pkgs.formats.yaml { }).generate "glow.yml" {
    style = "auto"; # tên style hoặc đường dẫn tới file JSON
    mouse = false; # hỗ trợ chuột (chỉ trong TUI)
    pager = false; # hiển thị markdown qua pager
    width = 100; # ngắt dòng ở độ rộng này
    all = false; # hiện cả file ẩn và file bị ignore
    loadRemoteImages = false; # không tải ảnh qua http(s), tránh lộ IP
  };
}
