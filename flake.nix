{
	inputs = {
		nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
		infra = {
			url = "github:ebrahim37/infra";
			flake = false;
		};
		# checksums of the rolling "latest" release, which packages/infra.nix downloads
		infra-bin = {
			url = "file+https://github.com/ebrahim37/infra/releases/download/latest/SHA256SUMS";
			flake = false;
		};
		home-manager = {
			url = "github:nix-community/home-manager";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		sops-nix = {
			url = "github:Mic92/sops-nix";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		# don't follow nixpkgs because Noctalia has its own binary cache
		noctalia.url = "github:noctalia-dev/noctalia/cachix";
	};

	nixConfig = {
		extra-substituters = [ "https://noctalia.cachix.org" ];
		extra-trusted-public-keys = [ "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=" ];
	};

	outputs =
		inputs@{ home-manager, infra, nixpkgs, sops-nix, ... }:
		let
			vars.user = {
				username = "ebrahim";
				name = "Ebrahim";
				gitEmail = "53321702+ebrahim37@users.noreply.github.com";
				sshPublicKey = "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVA+eDjlKS8zJvmjjK0BnUiSizaUPnpSb7gSeS8FxSbLPKKKQct9mupy3rLFO9pTxV8JLMJhW8DOAPUbRoqvTnUrB0F4n9ZQmmiZvylVZAhgXxCxpjRIzavxsJU0RVokINQgIYBbehuWgjD2mZTDEe3XIaMWETHLYJHRqNP0pnn69DkkFhrvXs5OmpTiRGsjrgAwUM+TVO/JFUIIu12uoD8koF1iet5ZnzmtybmPMAK8Eru2QzUuW+9EMwO7UDp94v4NasKhe6CLb2zj180XGa2fcS4PTLgpHr/JpCKYfGFaosbBEtYdKXZBvhQdgOlbPAj52onUbQN9JBpjJxI34cDlS8OQmKkdNXmp65Xs4VtLG2XPZNry2nq5DM95ywyCJGMQ3M/c3mExh61O4oEokJzl5hT7nMKAxpV8yLKV+UTbTdPZxmo1Bh0ePGrDQhNHBPwz+bXAmy500koma01F91lXzLjQZurMvZGBQyL89CD1rZ/bwXqkxZmUnj++Z9V7xaaXixID7gVUtJ+96+NKLjrreTi0VlMbHuRC6NptLtsxQTEFKNJCxPTyj42YdBidFmnIM/DZbBx/LXQfYtvd6sc4TxwD5/NXVDfDxooDxQ9fSVbjw/2xeu4Br15+xoYT/ayqEJHtrXZJXS2POJhAUSxV3B8pMP8WY4ApPvakzI9aJxEgpqCrGQPK1gwQBUVtz57643IZUDveyVDtzKJ8NYYDX6y8ip1hqJ1+Cs5RSgK0+FkLUkPtsVUwIFLKCEFYZvInET1tYe7vATtWMPu2yAzP0fFnDEb2B+jH3omWQXHPAkkTa/5AU6zgl5s8XXh8621wK9N7qqFfrWFNTQqncQJCsKoaHZttRHoEvZqnwTcXlBgA5zxOnRt3lAKxDdhKK7W+YuPdJXLQQnWupQJ5HJz6DujBxG9HpSXD9V4NwDOoO1okCm1nBlI4rctSKNP9qD4tEPJabYSsQRlVrs7TYxim0ZTPVNGtT/DpI+3PksfBLmhIl3ZrJaF66Gz0Sbz9VUQobGtEsd3tXEbjn0CsdGlYLfYjmb0LdYE0aXE379UWYNOdU/H2Ye/0WjrY2ZTyKaurymHd3jtSnrSCg4YZ3mQIPEno5xd93QiG7+mgYulWJA4+owTpAEXouSErjA994wHIzRl1zYo6YgkfOKC9r0wMuF1s0c3Ou84EHduCq/4tTkDGFeCuKrDhnOQFp+/6kFqsvTkflOYnHbpnEOwPkuTcyDlU7+SUi3nHr9i1rnSiueRvGUs8Kzq7sSuRc75+A+zsxPRspCodNdH1p5MK5/RrbO8jJ/Ig6MoYqqNtDE5SEiMuPwQh32/Ieu9gLOwuxhM3hppJFeJRsE4vK6yxv7pTRjBEkfTWDlpjaYaBHa8HXOF2QU4Vlaa6XL7ZnKVm9R3cIYGNMXkTCqDSYEHqaZfRggHxZpfi50Q/G0bj7s+OQv00I6jTb6AVGvxK+C/uhNCKXoZYz0NcdDEOIdbT4PZxEIgKLIW/qBAKa7JrvzYfp+V38hKXkPtfKv1rSw4llbuhEsldRVsJMC27h4VIIeiRh/A4Mu6DVqy9Vr/8wJPam/jjKJUdZ7IzMdpbrPqaBRqU3CUCzOYituH5CNDzWvI/MHjGWkvEvR4Pz5tsRx/ZT8bxrh/Gix9J3Q6XhrkuKWwkp8uSlHtbc5zNYuftfuEStVUAjx2h3i7tvvui8MLOziSuUzLqwtIRCNwL1VCxJpm2TIR2cldce0fEUVM1jcLNbwnUchSy/Dml4Y8yGyGZWx9D84uF6VvOZoMiE2QBsD7";
			};
			mkHost =
				hostName: system:
				let
					homeFiles = nixpkgs.legacyPackages.${system}.runCommand "home-files" { } ''
						mkdir -p "$out/.config" "$out/scripts"
						cp -R ${infra}/shared/cnc/files/home/.config/nvim "$out/.config/nvim"
						cp -R ${infra}/shared/cnc/files/home/.config/pi "$out/.config/pi"
						cp -R ${infra}/shared/cnc/files/scripts/common/. "$out/scripts/"
						chmod -R u+w "$out"

						cp -R ${./files}/. "$out/"
						find "$out/scripts" -type f -exec chmod 0755 {} +
					'';
					specialArgs = {
						inherit homeFiles inputs vars;
					};
				in
				nixpkgs.lib.nixosSystem {
					inherit specialArgs system;
					modules = [
						sops-nix.nixosModules.sops
						home-manager.nixosModules.home-manager
						./modules/common.nix
						./modules/desktop.nix
						(./hosts + "/${hostName}.nix")
						{
							home-manager = {
								useGlobalPkgs = true;
								useUserPackages = true;
								backupFileExtension = "hm-backup";
								extraSpecialArgs = specialArgs;
								sharedModules = [ inputs.noctalia.homeModules.default ];
								users.${vars.user.username} = import ./modules/home-manager.nix;
							};
						}
					];
				};
		in
		{
			nixosConfigurations = {
				pc-qemu = mkHost "pc-qemu" "x86_64-linux";
				mba-utm = mkHost "mba-utm" "aarch64-linux";
			};
			packages = {
				x86_64-linux.stremio-enhanced =
					nixpkgs.legacyPackages.x86_64-linux.callPackage ./packages/stremio-enhanced.nix { };
				aarch64-linux.stremio-enhanced =
					nixpkgs.legacyPackages.aarch64-linux.callPackage ./packages/stremio-enhanced.nix { };
			};
		};
}
