# nix/: cài đặt công cụ bằng Nix

Thư mục này mô tả **công cụ, dotfiles và cài đặt hệ thống** của máy. Không còn dùng GNU stow. Riêng `~/.config/nvim` là một repo git riêng ([nd2204/nvim-conf](https://github.com/nd2204/nvim-conf)), không nằm trong Nix.

```
nix/
├── flake.nix                 # input (nixpkgs, nix-darwin, home-manager) + cấu hình cho từng máy
├── flake.lock                # sinh ra ở lần build đầu tiên; nhớ commit file này
├── darwin/configuration.nix  # chỉ macOS: system.defaults, Touch ID cho sudo, Homebrew (cask, tap)
├── home/common.nix           # dùng chung Mac + Linux: các công cụ dòng lệnh
├── home/zsh.nix              # zsh: plugin, history, alias, PATH, fzf/zoxide/eza
├── home/zsh/                 # prompt.zsh, functions.zsh: nạp nguyên văn vào .zshrc
├── home/tmux.nix             # tmux: option cơ bản + plugin từ nixpkgs
├── home/tmux/tmux.conf       # phần còn lại của tmux.conf (phím tắt, theme)
├── home/ghostty.nix          # cấu hình Ghostty (app cài qua cask)
├── home/ghostty/shaders/     # shader để thử, link vào ~/.config/ghostty/shaders
├── home/programs.nix         # bash, bat, btop, lazygit, glow
└── home/omniwm.nix           # macOS: link ~/.config/omniwm -> ../omniwm, launch agent của shell sketchy
```

## zsh

Home Manager sinh ra `~/.zshenv` và `~/.config/zsh/{.zshenv,.zprofile,.zshrc}`; đừng sửa các file đó trực tiếp. Sửa `home/zsh.nix` (alias, biến môi trường, PATH, plugin) hoặc `home/zsh/*.zsh` (prompt, hàm), rồi `switch`.

- Không dùng oh-my-zsh. Plugin (autosuggestions, syntax-highlighting, completions, zsh-vi-mode) lấy từ nixpkgs.
- History ở `~/.local/state/zsh/history`; cache của compinit ở `~/.cache/zsh/`.
- Node do **fnm** quản lý (thay cho nvm): `fnm install 26`, `fnm default 26`. Khi `cd` vào thư mục có `.nvmrc`/`.node-version`, fnm tự đổi phiên bản. Gói npm cài toàn cục (`npm i -g`) gắn với từng phiên bản node.
- Trên macOS, PATH theo thứ tự: các thư mục trong `home.sessionPath`, Nix, Homebrew, hệ thống, Xcode. Homebrew và Xcode được đặt ở `environment.systemPath` trong `darwin/configuration.nix`.
- Đo thời gian khởi động: `for i in {1..10}; do /usr/bin/time zsh -i -c exit; done`. Muốn xem chỗ nào chậm thì đặt `programs.zsh.zprof.enable = true`.

## Dotfiles khác

Mọi file cấu hình dưới đây là symlink vào `/nix/store`, nên **chỉ đọc**: sửa file `.nix` tương ứng rồi `switch`. Thay đổi làm bên trong app (menu cài đặt của btop, `glow config`, ...) sẽ không được lưu.

| App | File được sinh ra | Sửa ở |
|---|---|---|
| tmux | `~/.config/tmux/tmux.conf` | `home/tmux.nix`, `home/tmux/tmux.conf` |
| Ghostty | `~/.config/ghostty/config` | `home/ghostty.nix` |
| bash | `~/.bashrc`, `~/.bash_profile`, `~/.profile` | `home/programs.nix` |
| bat, btop, lazygit, glow | `~/.config/<app>/...` | `home/programs.nix` |
| OmniWM | `~/.config/omniwm` → `~/dotfiles/omniwm` (**sửa được trực tiếp**, xem dưới) | `../omniwm/`, `home/omniwm.nix` |
| JankyBorders (viền cửa sổ) | launchd agent `org.nixos.jankyborders` | `services.jankyborders` trong `darwin/configuration.nix` |

- Mỗi app chỉ ghi những thiết lập **khác mặc định**. Xem đủ các khoá có thể đặt: `btop --default-config`, `lazygit --config`, `ghostty +show-config --default --docs`.
- Plugin tmux lấy từ `pkgs.tmuxPlugins` và được nạp ở cuối file, sau theme, vì `tmux-continuum` cần chèn hook tự lưu vào `status-right`. Không dùng TPM nữa; dữ liệu của resurrect nằm ở `~/.local/share/tmux/resurrect`.
- OmniWM tự ghi lại `settings.luau` và `shell.luau` khi đổi cài đặt trong app, nên `~/.config/omniwm` là symlink thẳng vào repo (`mkOutOfStoreSymlink`), không qua `/nix/store`: sửa xong có hiệu lực ngay, không cần switch, và thay đổi của app hiện trong `git diff`. Phần app tự cài/sinh (`shell/default`, style `celestial`, `omniwm.d.luau`) không được commit; trên máy mới, cài lại style `celestial` trong Settings > Styles & Widgets nếu cần. Shell `sketchy` cần `SketchyHelper.app` để đổi micro: chạy `omniwm/shell/sketchy/scripts/helper/install.sh` một lần.
- Config cho Windows (GlazeWM, Alacritty) nằm ở `../windows/`, là file thường để chép tay; Nix không quản lý.

| Cấu hình | Dùng cho | Lệnh áp dụng |
|---|---|---|
| `darwinConfigurations.duongmacbookair` | Mac (Apple Silicon) | `sudo darwin-rebuild switch --flake ~/dotfiles/nix#duongmacbookair` |
| `homeConfigurations."nd2204@linux"` | Linux không phải NixOS, x86_64 | `home-manager switch --flake ~/dotfiles/nix#nd2204@linux` |

> **Flakes chỉ thấy file đã `git add`.** Mỗi lần thêm file mới trong `nix/`, hãy `git add` nó trước khi build.

---

## Máy Mac mới

1. **Cài Homebrew.** Module `homebrew` của nix-darwin không tự cài Homebrew.
   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```
2. **Cài Nix** bằng installer chính thức (multi-user):
   ```bash
   curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install | sh
   ```
   Nếu muốn dùng Determinate Nix, xem mục "Nếu dùng Determinate Nix" bên dưới.
3. **Clone repo:** `git clone https://github.com/nd2204/dotfiles ~/dotfiles`. Nếu máy chưa có git, chạy `nix --extra-experimental-features 'nix-command flakes' run nixpkgs#git -- clone ...`.
4. **Áp dụng lần đầu.** Lúc này chưa có `darwin-rebuild` và flakes chưa bật:
   ```bash
   cd ~/dotfiles/nix
   sudo nix --extra-experimental-features 'nix-command flakes' \
     run nix-darwin/nix-darwin-26.11#darwin-rebuild -- switch --flake .#duongmacbookair
   ```
5. Nếu activation dừng với lỗi **"Unexpected files in /etc"**: đọc qua file nó liệt kê, đổi tên thành `*.before-nix-darwin`, rồi chạy lại bước 4. Trên máy hiện tại chắc chắn sẽ gặp lỗi này với `/etc/pam.d/sudo_local`, vì file đó được bật Touch ID bằng tay:
   ```bash
   sudo mv /etc/pam.d/sudo_local /etc/pam.d/sudo_local.before-nix-darwin
   ```
6. Clone cấu hình nvim: `git clone https://github.com/nd2204/nvim-conf ~/.config/nvim`. Cài node: `fnm install 26 && fnm default 26`. Các dotfiles khác đã được tạo ở bước 4.

Những thứ Nix **không** mang sang máy mới: SSH/GPG key, token và secrets, dữ liệu app, quyền bảo mật (Full Disk Access, Accessibility...), đăng nhập iCloud và App Store.

## Chuyển máy hiện tại sang Nix

Homebrew đang cài sẵn mọi thứ, nên lần `switch` đầu tiên **không gỡ gì cả** (`onActivation.cleanup = "none"`). Công cụ dòng lệnh sẽ được cài thêm một bản từ Nix vào `/etc/profiles/per-user/nd2204/bin`.

1. Cài Nix (bước 2 ở trên), rồi chạy bước 4 và 5.
2. Mở terminal mới và kiểm tra bản Nix đã có, ví dụ `ls /etc/profiles/per-user/nd2204/bin`.
3. Nix đứng trước Homebrew trong PATH (xem mục zsh), nên khi trùng thì bản Nix được dùng. Khi đã ổn, gỡ các bản Homebrew trùng với Nix. Homebrew sẽ từ chối gỡ gói nào đang là dependency của gói khác, như vậy là bình thường.
   ```bash
   brew uninstall bat btop ccache clang-format cloc cmake cmatrix dos2unix fd ffmpeg \
     firebase-cli fzf gh git git-cliff git-delta git-flow glab glow gradle herdr \
     imagemagick inetutils lazydocker lazygit lcov minisign mosquitto nmap pandoc \
     pipes-sh pipx plantuml poetry poppler posting premake railway rbenv ripgrep sl \
     stow supabase switchaudio-osx tmux uv vcpkg viu yazi yt-dlp zellij
   ```
4. Muốn Homebrew khớp đúng với `darwin/configuration.nix`:
   1. Đặt `homebrew.onActivation.cleanup = "check";` rồi `switch`. Nix-darwin sẽ liệt kê những gói ngoài danh sách mà không gỡ gì.
   2. Khi danh sách đó đúng, đổi thành `"uninstall"`.
   3. Không nên dùng `"zap"`: nó xoá cả dữ liệu của các app cask.

## Máy Linux

```bash
curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install | sh -s -- --daemon
git clone https://github.com/nd2204/dotfiles ~/dotfiles
nix --extra-experimental-features 'nix-command flakes' \
  run home-manager/release-26.11 -- switch --flake ~/dotfiles/nix#nd2204@linux
```

- Máy ARM thì sửa `system = "aarch64-linux"` trong `flake.nix`.
- Tên user khác `nd2204` thì sửa `user` trong `flake.nix`.
- Gói chỉ dành cho Linux đặt trong `lib.optionals isLinux [ ... ]` ở `home/common.nix`.

## Việc hằng ngày

| Việc | Lệnh |
|---|---|
| Thêm hoặc bớt công cụ | sửa `home/common.nix`, rồi `sudo darwin-rebuild switch --flake ~/dotfiles/nix` |
| Thử build trước, chưa áp dụng | `darwin-rebuild build --flake ~/dotfiles/nix` |
| Cập nhật phiên bản gói | `nix flake update --flake ~/dotfiles/nix`, rồi `switch`, rồi commit `flake.lock` |
| Quay về bản trước | `sudo darwin-rebuild --rollback` |
| Tìm tên gói | `nix search nixpkgs <tên>` hoặc https://search.nixos.org |

Mỗi 6 tháng có một bản nixpkgs mới (`26.05`, `26.11`, ...). Khi nâng cấp, đổi **cùng lúc** ba URL trong `flake.nix`: `nixpkgs-XX.YY`, `nix-darwin-XX.YY` và `release-XX.YY`. Giữ nguyên `home.stateVersion` và `system.stateVersion`.

## Nếu dùng Determinate Nix

Nix-darwin sẽ từ chối activation nếu phát hiện Determinate Nix. Trong `darwin/configuration.nix`:
- xoá `nix.settings...` và khối `nix.gc`;
- thêm `nix.enable = false;`.

## Bước tiếp theo (tuỳ chọn)

- **Cho Home Manager quản lý git config** qua `programs.git.settings` (thay `~/.gitconfig`). Repo này public trên GitHub, nên nếu đưa email vào `home/common.nix` thì email sẽ nằm công khai trong repo.
- **Secrets:** dùng sops-nix hoặc agenix. Chìa khoá giải mã vẫn phải tự mang sang máy mới.
