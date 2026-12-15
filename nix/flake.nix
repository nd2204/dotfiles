{
  description = "nd2204: macOS (nix-darwin + Home Manager) và Linux (Home Manager)";

  inputs = {
    # Từ 26.11 không còn kênh nixpkgs-*-darwin riêng: một input dùng cho cả Mac và Linux.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.11";

    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    # Nhánh Home Manager phải khớp với nhánh nixpkgs (release-26.11 <-> nixpkgs-26.11).
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, nixpkgs, nix-darwin, home-manager, ... }:
    let
      user = "nd2204";
    in
    {
      # ---------------------------------------------------------------- macOS
      # Lần đầu:   xem README.md
      # Các lần sau: sudo darwin-rebuild switch --flake ~/dotfiles/nix#duongmacbookair
      darwinConfigurations."duongmacbookair" = nix-darwin.lib.darwinSystem {
        specialArgs = { inherit inputs self user; };
        modules = [
          ./darwin/configuration.nix
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # Nếu Home Manager gặp file đã tồn tại, nó đổi tên file cũ thành *.backup thay vì dừng lại.
            home-manager.backupFileExtension = "backup";
            home-manager.users.${user} = import ./home/common.nix;
          }
        ];
      };

      # ---------------------------------------------------------------- Linux
      # Dùng trên Linux không phải NixOS (Arch, Ubuntu...):
      #   home-manager switch --flake ~/dotfiles/nix#nd2204@linux
      # Máy ARM thì đổi system thành "aarch64-linux".
      homeConfigurations."${user}@linux" = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
        };
        modules = [
          ./home/common.nix
          {
            home.username = user;
            home.homeDirectory = "/home/${user}";
            targets.genericLinux.enable = true;
          }
        ];
      };
    };
}
