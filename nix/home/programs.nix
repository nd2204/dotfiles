# Cấu hình các app dòng lệnh nhỏ. Mỗi app chỉ ghi những thiết lập khác mặc định.
#
# Các file config được link từ /nix/store nên chỉ đọc: sửa ở đây rồi switch.
# Thay đổi làm trong app (menu của btop, `glow config`, ...) sẽ không được lưu.
{ pkgs, ... }:
{
  # ------------------------------------------------------------------- bash
  # Không dùng bash hằng ngày: chỉ cần PATH và biến môi trường giống zsh
  # (Home Manager tạo ~/.profile, ~/.bash_profile, ~/.bashrc). Cài kèm bash 5,
  # vì /bin/bash của macOS (3.2) không chạy được phần completion.
  programs.bash = {
    enable = true;
    historyControl = [ "ignoreboth" ];
  };

  # -------------------------------------------------------------------- bat
  programs.bat = {
    enable = true;
    config = {
      theme = "ansi";
      style = "auto";
      italic-text = "always";
      map-syntax = [ "*.ino:C++" ];
    };
  };

  # ------------------------------------------------------------------- btop
  programs.btop = {
    enable = true;
    settings = {
      color_theme = "TTY";
      theme_background = false;
      vim_keys = true;
      shown_boxes = "cpu mem proc";
      update_ms = 1000;
      proc_sorting = "cpu direct";
      cpu_graph_upper = "total";
      cpu_graph_lower = "total";
      net_auto = false;
    };
  };

  # ---------------------------------------------------------------- lazygit
  programs.lazygit = {
    enable = true;
    # Không tạo hàm `lg` (cd theo repo khi thoát): zsh đã có alias lg=lazygit.
    enableBashIntegration = false;
    enableZshIntegration = false;
    settings = {
      gui.theme = {
        inactiveBorderColor = [ "grey" ];
        selectedLineBgColor = [ "blue" ];
        inactiveViewSelectedLineBgColor = [ "bold" ];
      };
      git.diffRenderers = [
        {
          command = ''delta --dark --paging=never --line-numbers --hyperlinks --hyperlinks-file-link-format="lazygit-edit://{path}:{line}"'';
        }
      ];
      os = {
        editPreset = "nvim";
        editInTerminal = true;
      };
      services."gitlab.hamsa.co" = "gitlab:gitlab.hamsa.co";
      keybinding.universal = {
        quit = [ "q" "<ctrl+c>" ];
        prevItem = [ "<up>" "k" ];
        nextItem = [ "<down>" "j" ];
        gotoTop = [ "<" "<home>" ];
        gotoBottom = [ ">" "<end>" ];
        prevBlock = [ "<left>" "h" "<backtab>" ];
        nextBlock = [ "<right>" "l" "<tab>" ];
        moveWordLeft = "<ctrl+left>";
        moveWordRight = "<ctrl+right>";
        backspaceWord = "<ctrl+backspace>";
        forwardDeleteWord = "<ctrl+delete>";
        confirmInEditor = [ "<ctrl+enter>" "<ctrl+s>" ];
        scrollUpMain = [ "<pgup>" "K" "<ctrl+u>" ];
        scrollDownMain = [ "<pgdown>" "J" "<ctrl+d>" ];
        diffingMenu = [ "W" "<ctrl+e>" ];
      };
    };
  };

  # ------------------------------------------------------------------- glow
  xdg.configFile."glow/glow.yml".source = (pkgs.formats.yaml { }).generate "glow.yml" {
    style = "auto"; # tên style hoặc đường dẫn tới file JSON
    mouse = false; # hỗ trợ chuột (chỉ trong TUI)
    pager = false; # hiển thị markdown qua pager
    width = 100; # ngắt dòng ở độ rộng này
    all = false; # hiện cả file ẩn và file bị ignore
    loadRemoteImages = false; # không tải ảnh qua http(s), tránh lộ IP
  };
}
