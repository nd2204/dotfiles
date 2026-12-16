{ pkgs, lib, self, user, ... }:
{
  nixpkgs.hostPlatform = "aarch64-darwin";
  nixpkgs.config.allowUnfree = true;

  # Cấu hình này dành cho Nix cài bằng installer chính thức (nixos.org) hoặc Lix:
  # nix-darwin tự quản lý Nix và bật flakes.
  # Nếu bạn cài Determinate Nix: xoá dòng dưới và đặt `nix.enable = false;`
  # (khi đó các option nix.* như nix.gc không dùng được nữa).
  nix.settings.experimental-features = "nix-command flakes";

  # Store của Nix chỉ lớn dần; dọn generation cũ hơn 30 ngày mỗi tuần.
  nix.gc = {
    automatic = true;
    options = "--delete-older-than 30d";
  };

  system.primaryUser = user;
  users.users.${user}.home = "/Users/${user}"; # Home Manager lấy homeDirectory từ đây

  # ------------------------------------------------------------ macOS settings
  # Các giá trị dưới đây được đọc từ máy hiện tại bằng `defaults read` (2026-12-12).
  # Lưu ý: xoá một dòng khỏi đây KHÔNG đưa cài đặt về mặc định; nix-darwin chỉ ghi, không xoá.
  system.defaults = {
    dock = {
      autohide = true;
      tilesize = 42;
      orientation = "bottom";
      show-recents = true;
      mru-spaces = false;
    };
    finder = {
      ShowPathbar = true;
      FXPreferredViewStyle = "Nlsv"; # List view
    };
    NSGlobalDomain = {
      KeyRepeat = 2;
      InitialKeyRepeat = 15;
      ApplePressAndHoldEnabled = false;
      AppleInterfaceStyle = "Dark";
      _HIHideMenuBar = true;
      "com.apple.swipescrolldirection" = false;
    };
    trackpad.Clicking = true;
    spaces.spans-displays = false;
  };

  # Touch ID cho sudo (máy hiện tại đang bật qua /etc/pam.d/sudo_local).
  security.pam.services.sudo_local.touchIdAuth = true;

  # ---------------------------------------------------------------------- zsh
  # Cấu hình zsh của user nằm ở home/zsh.nix. /etc/zshrc chỉ còn phần tối thiểu:
  # không compinit (Home Manager gọi một lần, có cache), không prompt mặc định.
  programs.zsh.enableCompletion = false;
  programs.zsh.enableBashCompletion = false;
  programs.zsh.promptInit = "";

  # Homebrew đứng sau các profile của Nix (order 1000) và trước /usr/local/bin (1200);
  # Xcode đứng cuối. Thay cho `eval "$(brew shellenv)"`.
  environment.systemPath = lib.mkMerge [
    (lib.mkOrder 1100 [ "/opt/homebrew/bin:/opt/homebrew/sbin" ])
    (lib.mkOrder 1300 [ "/Applications/Xcode.app/Contents/Developer/usr/bin" ])
  ];
  environment.variables = {
    HOMEBREW_PREFIX = "/opt/homebrew";
    HOMEBREW_CELLAR = "/opt/homebrew/Cellar";
    HOMEBREW_REPOSITORY = "/opt/homebrew";
  };

  # ------------------------------------------------------------------ Dịch vụ
  # Viền cho cửa sổ đang focus (JankyBorders), chạy bằng launchd agent của user.
  services.jankyborders = {
    enable = true;
    style = "round";
    width = 5.0;
    active_color = "0xffb8bb26";
    inactive_color = "0x00000000";
  };

  # ------------------------------------------------------------------ Homebrew
  # Module này KHÔNG tự cài Homebrew: trên máy mới phải cài Homebrew trước.
  # Phiên bản cài qua Homebrew không bị flake.lock ghim.
  # Công cụ dòng lệnh đã chuyển sang Nix nằm trong home/common.nix; ở đây chỉ còn
  # app GUI, font, các tap riêng, và những gói không có/không hợp để lấy từ nixpkgs.
  homebrew = {
    enable = true;

    # "none" = không gỡ gì cả. Sau khi đã chuyển xong và gỡ bản brew trùng với Nix,
    # đổi thành "uninstall" để Homebrew khớp đúng với danh sách này (xem README).
    onActivation.cleanup = "none";

    taps = [
      "apple/apple"
      "deskflow/tap"
      "espressif/eim"
      "libracoder/kiri"
    ];

    brews = [
      # Tap riêng / dịch vụ chạy nền: giữ ở Homebrew để không đổi cách đang chạy.
      "espressif/eim/eim"
      "tailscale"

      # Không có trong nixpkgs, hoặc trùng tên nhưng là phần mềm khác.
      "bookokrat"
      "mole" # nixpkgs `mole` là công cụ SSH tunnel, không phải trình dọn máy Mac
      "nx"
      "docker-machine"

      # Docker CLI: đi cùng OrbStack, giữ ở Homebrew để không đụng PATH của OrbStack.
      "docker"
      "docker-compose"
      "docker-credential-helper"

      # Gói phụ thuộc vào Xcode/hệ thống, hoặc sẽ thay thế công cụ có sẵn của macOS.
      "cocoapods"
      "gdb"
      "make" # bản Homebrew cài thành `gmake`; gnumake của Nix sẽ đè lên `make` của macOS
      "gnu-getopt"
      "neovim"
      "neovide"

      # Thư viện (để build project); Nix không cài thư viện kiểu toàn cục.
      "girara"
      "hidapi"
      "libgit2@1.8"
      "libpq"
      "libslirp"
    ];

    casks = [
      "cursor"
      "dbeaver-community"
      "figma"
      "flutter"
      "font-hack-nerd-font"
      "font-jetbrains-mono-nerd-font"
      "font-roboto-mono-nerd-font"
      "font-roboto-serif"
      "ghostty"
      "gonhanh" # bộ gõ tiếng Việt (thay GoTiengViet); tự cập nhật
      "grok-build-app"
      "libreoffice"
      "ngrok"
      "notion"
      "omniwm"
      "orbstack"
      "qmk-toolbox"
      "rar"
      "raycast"
      "sf-symbols"
      "spotify"
      "xquartz"
    ];

    masApps = { }; # máy hiện tại không có app App Store nào được quản lý
  };

  system.configurationRevision = self.rev or self.dirtyRev or null;
  system.stateVersion = 6; # theo template nix-darwin; không tự đổi
}
