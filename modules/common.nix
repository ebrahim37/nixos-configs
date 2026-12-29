{
	config,
	inputs,
	pkgs,
	vars,
	...
}:
let
	userName = vars.user.username;
in
{
	nixpkgs.config.allowUnfree = true;

	nix = {
		registry.nixpkgs.flake = inputs.nixpkgs;
		settings = {
			auto-optimise-store = true;
			experimental-features = [ "nix-command" "flakes" ];
			trusted-users = [ "root" userName ];
		};
		gc = {
			automatic = true;
			dates = "weekly";
			options = "--delete-older-than 14d";
		};
	};

	boot = {
		loader = {
			systemd-boot.enable = true;
			timeout = 1;
		};
		initrd.luks.devices.cryptroot.device = "/dev/disk/by-partlabel/nixos-luks";
		tmp.cleanOnBoot = true;
		kernel.sysctl = {
			"vm.swappiness" = 180;
			"vm.watermark_boost_factor" = 0;
			"vm.watermark_scale_factor" = 125;
			"vm.page-cluster" = 0;
		};
	};

	fileSystems = {
		"/" = {
			device = "/dev/disk/by-label/nixos";
			fsType = "ext4";
			options = [ "noatime" ];
		};
		"/boot" = {
			device = "/dev/disk/by-label/BOOT";
			fsType = "vfat";
			options = [ "fmask=0077" "dmask=0077" ];
		};
	};

	zramSwap = {
		enable = true;
		memoryPercent = 100;
		priority = 100;
	};

	networking = {
		firewall.enable = false;
		networkmanager = {
			enable = true;
			dispatcherScripts = [
				{
					type = "basic";
					source = pkgs.writeShellScript "50-tailscale-udp-gro" ''
						if [ "$2" != "up" ]; then
							exit 0
						fi

						NETDEV="$(${pkgs.iproute2}/bin/ip -o route get 8.8.8.8 | ${pkgs.coreutils}/bin/cut -f 5 -d " ")"
						"${pkgs.ethtool}/sbin/ethtool" -K "$NETDEV" rx-udp-gro-forwarding on rx-gro-list off
					'';
				}
			];
		};
	};

	time.timeZone = "America/Toronto";

	users.users.${userName} = {
		isNormalUser = true;
		uid = 1000;
		description = vars.user.name;
		extraGroups = [ "audio" "networkmanager" "podman" "video" "wheel" ];
		openssh.authorizedKeys.keys = [ vars.user.sshPublicKey ];
	};

	security.sudo = {
		wheelNeedsPassword = false;
		extraConfig = ''
			Defaults env_keep += "SYSTEMD_PAGER"
		'';
	};

	services = {
		openssh = {
			enable = true;
			# post-quantum only
			hostKeys = [
				{
					type = "mldsa44-ed25519";
					path = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
				}
			];
			settings = {
				PermitRootLogin = "no";
				PasswordAuthentication = false;
				KbdInteractiveAuthentication = false;
				KexAlgorithms = [
					"mlkem768x25519-sha256"
					"sntrup761x25519-sha512"
					"sntrup761x25519-sha512@openssh.com"
				];
				PubkeyAcceptedAlgorithms = "ssh-mldsa44-ed25519";
			};
		};
		tailscale = {
			enable = true;
			useRoutingFeatures = "both";
			extraSetFlags = [
				"--accept-routes"
				"--advertise-exit-node"
				"--exit-node="
			];
		};
		locate.enable = true;
	};

	programs.nix-ld.enable = true;

	virtualisation.podman.enable = true;

	environment = {
		shellAliases.ll = null; # would conflict with ~/scripts/ll (from infra repo)
		variables = {
			EDITOR = "nvim";
			VISUAL = "nvim";
			SYSTEMD_PAGER = "cat";
		};
		systemPackages = with pkgs; [
			(callPackage ../packages/infra.nix { sums = inputs.infra-bin; })
			age
			btop
			bubblewrap
			claude-code
			codex
			croc
			cryptsetup
			ethtool
			eza
			# for pi
			fd
			git
			http-server
			kicad
			ncdu
			neovim
			nodejs
			pnpm
			ripgrep
			sops
			(vim-full.customize {
				name = "vim";
				vimrcConfig.customRC = builtins.readFile (inputs.infra + "/shared/cnc/files/vimrc");
			})
			unrar
			unzip
			waypipe
		];
	};

	systemd = {
		oomd = {
			enableRootSlice = true;
			enableSystemSlice = true;
			enableUserSlices = true;
		};
		tmpfiles.rules = [
			"d /home/${userName}/.ssh 0700 ${userName} users - -"
			"d /home/${userName}/.config/git 0700 ${userName} users - -"
		];
	};

	sops = {
		defaultSopsFile = ../secrets.yaml;
		age.keyFile = "/var/lib/sops-nix/key.txt";
		secrets =
			let
				userSecret = mode: {
					inherit mode;
					owner = userName;
					group = "users";
				};
			in
			{
				enc_priv_ssh_private_key = userSecret "0400" // { path = "/home/${userName}/.ssh/id_ed25519"; };
				enc_priv_ssh_private_key2 = userSecret "0400" // { path = "/home/${userName}/.ssh/id_mldsa44_ed25519"; };
				enc_priv_github_token = userSecret "0400";
				enc_priv_croc_pass = userSecret "0400" // { path = "/run/secrets/croc_password"; };
				enc_priv_croc_secret = userSecret "0400" // { path = "/run/secrets/croc_secret"; };
				enc_priv_ntfy_token = userSecret "0400" // { path = "/run/secrets/ntfy_token"; };
				enc_priv_headscale_widget_token = userSecret "0400";
				enc_priv_tailnet_expected_up = userSecret "0400";
				enc_priv_tailnet_expected_down = userSecret "0400";
			};
		templates."ntfy-client.yml" = {
			owner = userName;
			content = builtins.toJSON {
				default-host = "https://ntfy.ebra.dev";
				default-token = config.sops.placeholder.enc_priv_ntfy_token;
				subscribe = map (topic: {
					inherit topic;
					command = "$HOME/scripts/ntfy-noctalia-notify";
				}) [ "email" "monitor" "omp" ];
			};
		};
	};
}
