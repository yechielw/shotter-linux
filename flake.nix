{
  description = "Shotter — a pixel-perfect, Wayland-native screenshot tool";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };

  outputs = inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" ];
      perSystem = { pkgs, self', ... }:
        let
          runtimeTools = with pkgs; [
            grim
            slurp
            tesseract
            zbar
            curl
          ];
          qt = pkgs.kdePackages;
        in {
          packages.default = qt.mkKdeDerivation {
            pname = "shotter";
            version = "0.1.0";
            src = pkgs.lib.cleanSourceWith {
              src = ./.;
              filter = path: type:
                let name = builtins.baseNameOf path;
                in pkgs.lib.cleanSourceFilter path type
                  && !(builtins.elem name [ "build" "result" ".git" ".cache" ".direnv" ])
                  && !(pkgs.lib.hasSuffix ".dmg" name);
            };

            extraNativeBuildInputs = with pkgs; [ cmake ninja pkg-config dbus qt.wrapQtAppsHook ];
            extraBuildInputs = [
              qt.qtbase
              qt.qtdeclarative
              qt.qtwayland
              qt.qtsvg
              qt.layer-shell-qt
            ];

            doCheck = true;
            preCheck = ''
              export QT_QPA_PLATFORM=offscreen
              export QML_IMPORT_PATH=${qt.qtdeclarative}/lib/qt-6/qml
            '';

            postInstall = ''
              wrapProgram "$out/bin/shotter" \
                --prefix PATH : ${pkgs.lib.makeBinPath runtimeTools} \
                --set-default QT_QPA_PLATFORM wayland
            '';
            meta = {
              description = "A fast, precise screenshot editor for Wayland";
              homepage = "https://github.com/yechiel/shotter-linux";
              license = pkgs.lib.licenses.gpl3Plus;
              platforms = pkgs.lib.platforms.linux;
              mainProgram = "shotter";
            };
          };

          apps.default = {
            type = "app";
            program = "${self'.packages.default}/bin/shotter";
          };

          devShells.default = pkgs.mkShell {
            inputsFrom = [ self'.packages.default ];
            packages = runtimeTools ++ (with pkgs; [
              clang-tools
              cmake-format
            ]);
            QT_QPA_PLATFORM = "wayland";
            QML_IMPORT_PATH = "${qt.qtdeclarative}/lib/qt-6/qml";
            QT_PLUGIN_PATH = pkgs.lib.makeSearchPath "lib/qt-6/plugins" [ qt.qtbase qt.qtdeclarative qt.qtwayland qt.qtsvg ];
          };
        };
    };
}
