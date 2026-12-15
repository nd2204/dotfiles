# Cấu hình Ghostty (~/.config/ghostty). Bản thân app cài qua Homebrew cask
# (darwin/configuration.nix), nên ở đây chỉ sinh file config: package = null.
{ ... }:
{
  programs.ghostty = {
    enable = true;
    package = null;

    # Ghostty tự chèn shell integration vào zsh; bật thêm ở đây sẽ nạp hai lần.
    enableBashIntegration = false;
    enableZshIntegration = false;
    enableFishIntegration = false;
    systemd.enable = false; # cần package, chỉ có ý nghĩa trên Linux

    settings = {
      font-family = "RobotoMono Nerd Font Md";
      font-family-bold = "RobotoMono Nerd Font";
      font-size = 12;
      adjust-cell-height = "10%";

      window-padding-balance = true;
      window-padding-x = 8;
      window-padding-y = 6;
      window-colorspace = "display-p3";
      macos-titlebar-style = "hidden";

      background-opacity = "0.85";
      background-blur = "macos-glass-regular";

      # Thử shader: bỏ comment dòng dưới (file nằm trong ./ghostty/shaders).
      # custom-shader = "shaders/cursor_sweep.glsl";

      # Gruvbox (tối)
      palette = [
        "0=#45403d"
        "1=#e67e80"
        "2=#b8bb26"
        "3=#fabd2f"
        "4=#83a598"
        "5=#d3869b"
        "6=#8ec07c"
        "7=#d5c4a1"
        "8=#45403d"
        "9=#fe8019"
        "10=#b8bb26"
        "11=#f28534"
        "12=#bdae93"
        "13=#d5c4a1"
        "14=#d65d0e"
        "15=#d5c4a1"
      ];
      background = "#010101";
      foreground = "#d5c4a1";
      bold-color = "#fbf1c7";
      selection-background = "#333333";
      selection-foreground = "#d5c4a1";

      cursor-style = "bar";
      cursor-color = "#d5c4a1";
      cursor-opacity = "0.8";
      mouse-hide-while-typing = true;
    };
  };

  xdg.configFile."ghostty/shaders".source = ./ghostty/shaders;
}
