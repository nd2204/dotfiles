# OmniWM (trình quản lý cửa sổ, cài qua cask ở darwin/configuration.nix).
#
# Cấu hình nằm ở ~/dotfiles/omniwm, KHÔNG copy vào /nix/store: ~/.config/omniwm là
# symlink trỏ thẳng vào thư mục đó (mkOutOfStoreSymlink), vì OmniWM tự ghi lại
# settings.luau và shell.luau khi đổi cài đặt trong app. Mọi thay đổi hiện ngay trong
# `git diff`; không cần switch sau khi sửa.
#
# Những phần OmniWM tự cài/sinh ra (shell/default, shell/celestial, omniwm.d.luau)
# bị bỏ qua trong ../../omniwm/.gitignore.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  dir = "${config.home.homeDirectory}/dotfiles/omniwm";
in
lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
  xdg.configFile."omniwm".source = config.lib.file.mkOutOfStoreSymlink dir;

  # Đẩy IP, thông tin Wi-Fi và danh sách micro vào thanh bar của shell "sketchy"
  # (biến ctx.data.vars.*), khi mạng thay đổi và mỗi 60 giây.
  launchd.agents.sketchy-push-ip = {
    enable = true;
    config = {
      ProgramArguments = [
        "/bin/sh"
        "${dir}/shell/sketchy/scripts/push-ip.sh"
      ];
      RunAtLoad = true;
      StartInterval = 60;
      WatchPaths = [ "/Library/Preferences/SystemConfiguration" ];
      StandardOutPath = "/dev/null";
      StandardErrorPath = "/dev/null";
    };
  };
}
