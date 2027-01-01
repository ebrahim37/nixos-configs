{
	inputs,
	lib,
	osConfig,
	pkgs,
	vars,
	...
}:
let
	cnc = inputs.infra + "/shared/cnc/files";
	piConfig = cnc + "/home/.config/pi";
	scriptFiles = dir:
		lib.mapAttrs' (
			name: _: lib.nameValuePair "scripts/${name}" { source = dir + "/${name}"; }
		) (builtins.readDir dir);
in
{
	dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

	home = {
		username = vars.user.username;
		homeDirectory = "/home/${vars.user.username}";
		stateVersion = osConfig.system.stateVersion;
		packages = with pkgs; [
			foot
			fuzzel
			jq
			libnotify
			ntfy-sh
			(python3.withPackages (pythonPackages: [ pythonPackages.dbus-python ]))
			xdg-utils
		];
		file = scriptFiles (cnc + "/scripts/common") // scriptFiles ../files/scripts // {
			".local/share/noctalia/plugins/homelab-status" = {
				source = ../files/noctalia-plugins/homelab-status;
				recursive = true;
			};
			".config/nvim" = {
				source = inputs.infra + "/shared/cnc/files/home/.config/nvim";
				recursive = true;
			};
			".config/pi" = {
				source = piConfig;
				recursive = true;
			};
			".ssh/config".source = inputs.infra + "/shared/cnc/files/ssh_config";
		};
	};

	programs = {
		bash = {
			enable = true;
			# these are available in non-login shells
			bashrcExtra = ''
				export PNPM_HOME="$HOME/.local/share/pnpm"
				export PATH="$HOME/scripts:$PNPM_HOME/bin:$PATH"
				export CROC_BIN="${pkgs.croc}/bin/croc"
				export CROC_SECRETS_DIR=/run/secrets
				export PI_CODING_AGENT_DIR="$HOME/.config/pi"
				export npm_config_cache=/var/tmp/npm-cache
			'';
			# login shells only
			profileExtra = ''
				if [ -z "''${TMUX:-}" ] && { [ -n "''${SSH_TTY:-}" ] || [ "''${TERM:-}" = foot ]; }; then
					if ! tmux has-session -t '=main' 2>/dev/null; then
						exec tmux new-session -s main \
							"bash -l; tmux detach-client -s =main"
					fi

					main_group=$(tmux display-message -p -t '=main' '#{session_group}')
					if [ -n "$main_group" ] && ! tmux list-clients -F '#{session_group}' | grep -Fqx "$main_group"; then
						exec tmux attach-session -t '=main'
					elif [ -z "$main_group" ] && ! tmux list-clients -F '#{session_name}' | grep -Fqx main; then
						exec tmux attach-session -t '=main'
					fi

					client_tmux_session="client-$$"
					tmux new-session -d -s "$client_tmux_session" -t main
					tmux new-window -t "$client_tmux_session:" -c "$HOME" \
						"bash -l; tmux kill-session -t =$client_tmux_session"

					cleanup_client_tmux_session() {
						tmux kill-session -t "=$client_tmux_session" 2>/dev/null || true
					}
					trap cleanup_client_tmux_session EXIT HUP INT TERM
					tmux attach-session -t "=$client_tmux_session"
					exit
				fi
			'';
			initExtra = ''
				PS1='\[\e[31m\][\[\e[33m\]\u\[\e[32m\]@\[\e[34m\]\h \[\e[35m\]\W\[\e[31m\]]\[\e[m\]\$ '

				__update_foot_title() {
					local title="''${PWD/#"$HOME"/\~}"
					printf '\e]2;%s\a' "$title"
				}
				PROMPT_COMMAND=(__update_foot_title "''${PROMPT_COMMAND[@]}")
			'';
			shellAliases = {
				sc = "systemctl --user";
				ssc = "sudo systemctl";
				jc = "journalctl --user -u";
				jjc = "journalctl -u";
			};
		};
		btop = {
			enable = true;
			settings = {
				theme_background = false;
				disable_presets = "Custom";
				shown_boxes = "mem cpu net proc";
				proc_gradient = false;
				cpu_graph_lower = "system";
				cpu_invert_lower = false;
				freq_mode = "range";
				swap_disk = false;
				swap_upload_download = true;
			};
		};
		firefox = {
			enable = true;
			package = pkgs.firefox-devedition;
			policies.ExtensionSettings = {
				"uBlock0@raymondhill.net" = {
					installation_mode = "normal_installed";
					install_url = "https://addons.mozilla.org/firefox/downloads/latest/uBlock0@raymondhill.net/latest.xpi";
					private_browsing = true;
				};
				"{446900e4-71c2-419f-a6a7-df9c091e268b}" = {
					installation_mode = "normal_installed";
					install_url = "https://addons.mozilla.org/firefox/downloads/latest/{446900e4-71c2-419f-a6a7-df9c091e268b}/latest.xpi";
					private_browsing = true;
				};
			};
			profiles."dev-edition-default" = {
				id = 0;
				extraConfig = builtins.readFile ../files/firefox/user.js;
				userChrome = ../files/firefox/chrome/userChrome.css;
			};
		};
		foot = {
			enable = true;
			server.enable = true;
			settings = {
				main = {
					font = "JetBrainsMono Nerd Font:size=11.5";
					# so .profile attaches it to tmux like an ssh session
					login-shell = "yes";
				};
				cursor.style = "beam";
				# highlight alerted window in niri, and play bell sound
				bell = {
					urgent = "yes";
					command-focused = "yes";
					command = "${pkgs.pipewire}/bin/pw-play ${pkgs.sound-theme-freedesktop}/share/sounds/freedesktop/stereo/bell.oga";
				};
			};
		};
		git = {
			enable = true;
			settings = {
				user = {
					name = vars.user.name;
					email = vars.user.gitEmail;
				};
				credential."https://github.com".helper = "!f() { echo username=ebrahim37; echo password=$(cat /run/secrets/enc_priv_github_token); }; f";
				init.defaultBranch = "main";
				push.autoSetupRemote = true;
			};
		};
		home-manager.enable = true;
		noctalia = {
			enable = true;
			systemd.enable = true;
		};
		tmux = {
			enable = true;
			extraConfig = builtins.readFile (inputs.infra + "/shared/cnc/files/home/.config/tmux/tmux.conf");
		};
	};

	systemd.user = {
		startServices = "sd-switch";
		services.ntfy-noctalia = {
			Unit = {
				Description = "Forward ntfy messages to Noctalia notifications";
				Documentation = "https://docs.ntfy.sh/subscribe/cli/";
				After = [ "noctalia.service" ];
				PartOf = [ "noctalia.service" ];
			};
			Service = {
				ExecStart = "${pkgs.ntfy-sh}/bin/ntfy subscribe --config ${osConfig.sops.templates."ntfy-client.yml".path} --from-config";
				Restart = "always";
				RestartSec = 5;
			};
			Install.WantedBy = [ "noctalia.service" ];
		};
	};
	services.tailscale-systray.enable = true;

	xdg = {
		enable = true;
		configFile = {
			"noctalia/config.toml".source = ../files/noctalia-config.toml;
			"niri/config.kdl".text = ''
				input {
					touchpad {
						tap
						natural-scroll
					}
					focus-follows-mouse max-scroll-amount="0%"
				}

				${pkgs.lib.optionalString (osConfig.networking.hostName == "pc-qemu") ''
					output "Virtual-1" {
						mode "3440x1440@99.991"
					}
				''}

				${pkgs.lib.optionalString (osConfig.networking.hostName == "mba-utm") ''
					output "Virtual-1" {
						mode "2560x1600@59.987"
						scale 1.4
					}
				''}

				layout {
					gaps 10
					focus-ring {
						off
					}
					border {
						width 2
						active-color "#89b4fa"
						inactive-color "#45475a"
					}
				}

				prefer-no-csd

				debug {
					// let external links focus the firefox window that receives the tab
					honor-xdg-activation-with-invalid-serial
				}

				cursor {
					xcursor-theme "Bibata-Modern-Ice"
					xcursor-size 24
				}

				hotkey-overlay {
					skip-at-startup
				}

				screenshot-path "~/Downloads/Screenshot %Y-%m-%d %H-%M-%S.png"

				blur {
					passes 3
					offset 3
					saturation 1.17
				}

				window-rule {
					geometry-corner-radius 12
					clip-to-geometry true
				}

				window-rule {
					match app-id=r#"firefox-devedition$"# title="^Picture-in-Picture$"
					open-floating true
				}

				window-rule {
					match app-id=r#"^(firefox-devedition|org\.gnome\.Nautilus)$"#
					open-maximized-to-edges false
				}

				layer-rule {
					match namespace=r#"^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd)$"#
					background-effect {
						xray false
					}
				}

				binds {
					Mod+E { spawn "nautilus" "--new-window"; }
					Mod+B { spawn "firefox-devedition"; }
					Mod+J { spawn "stremio-enhanced"; }
					Mod+Return { spawn "footclient"; }
					Mod+backslash { spawn "/home/${vars.user.username}/scripts/ssh-menu"; }
					Mod+BackSpace { spawn "/home/${vars.user.username}/scripts/remote-nvim-menu"; }
					Mod+Space { spawn "noctalia" "msg" "panel-toggle" "launcher"; }
					Mod+V { spawn "noctalia" "msg" "panel-toggle" "clipboard"; }
					Mod+F { maximize-column; }
					Mod+M { maximize-window-to-edges; }
					Mod+Shift+F { fullscreen-window; }
					Mod+Q repeat=false { close-window; }
					Mod+L { spawn "noctalia" "msg" "session" "lock"; }
					Mod+S { spawn "noctalia" "msg" "panel-toggle" "control-center"; }
					Mod+Comma { spawn "noctalia" "msg" "settings-toggle"; }
					Mod+Shift+P { spawn "noctalia" "msg" "panel-toggle" "session"; }

					Mod+Left { focus-column-left; }
					Mod+Right { focus-column-right; }
					Mod+Up { focus-window-up; }
					Mod+Down { focus-window-down; }
					Mod+Shift+Left { move-column-left; }
					Mod+Shift+Right { move-column-right; }
					Mod+Shift+Up { move-window-up; }
					Mod+Shift+Down { move-window-down; }

					Mod+WheelScrollDown cooldown-ms=150 { focus-workspace-down; }
					Mod+WheelScrollUp cooldown-ms=150 { focus-workspace-up; }

					Mod+1 { focus-workspace 1; }
					Mod+2 { focus-workspace 2; }
					Mod+3 { focus-workspace 3; }
					Mod+4 { focus-workspace 4; }
					Mod+5 { focus-workspace 5; }
					Mod+6 { focus-workspace 6; }
					Mod+7 { focus-workspace 7; }
					Mod+8 { focus-workspace 8; }
					Mod+9 { focus-workspace 9; }
					Mod+Shift+1 { move-column-to-workspace 1; }
					Mod+Shift+2 { move-column-to-workspace 2; }
					Mod+Shift+3 { move-column-to-workspace 3; }
					Mod+Shift+4 { move-column-to-workspace 4; }
					Mod+Shift+5 { move-column-to-workspace 5; }
					Mod+Shift+6 { move-column-to-workspace 6; }
					Mod+Shift+7 { move-column-to-workspace 7; }
					Mod+Shift+8 { move-column-to-workspace 8; }
					Mod+Shift+9 { move-column-to-workspace 9; }

					Print { screenshot-screen; }
					Mod+Print { screenshot; }

					XF86AudioRaiseVolume allow-when-locked=true { spawn "noctalia" "msg" "volume-up"; }
					XF86AudioLowerVolume allow-when-locked=true { spawn "noctalia" "msg" "volume-down"; }
					XF86AudioMute allow-when-locked=true { spawn "noctalia" "msg" "volume-mute"; }
					XF86MonBrightnessUp allow-when-locked=true { spawn "noctalia" "msg" "brightness-up"; }
					XF86MonBrightnessDown allow-when-locked=true { spawn "noctalia" "msg" "brightness-down"; }
					Alt+Tab repeat=false { spawn "noctalia" "msg" "window-switcher"; }
				}
			'';
		};
		mimeApps = {
			enable = true;
			defaultApplications = {
				"audio/flac" = [ "vlc.desktop" ];
				"audio/mpeg" = [ "vlc.desktop" ];
				"audio/ogg" = [ "vlc.desktop" ];
				"audio/wav" = [ "vlc.desktop" ];
				"video/mp4" = [ "vlc.desktop" ];
				"video/mpeg" = [ "vlc.desktop" ];
				"video/webm" = [ "vlc.desktop" ];
				"video/x-matroska" = [ "vlc.desktop" ];
				"video/x-msvideo" = [ "vlc.desktop" ];
				"image/gif" = [ "imv.desktop" ];
				"image/jpeg" = [ "imv.desktop" ];
				"image/png" = [ "imv.desktop" ];
				"image/webp" = [ "imv.desktop" ];
				"inode/directory" = [ "org.gnome.Nautilus.desktop" ];
				"image/svg+xml" = [ "firefox-devedition.desktop" ];
				"text/html" = [ "firefox-devedition.desktop" ];
				"x-scheme-handler/http" = [ "firefox-devedition.desktop" ];
				"x-scheme-handler/https" = [ "firefox-devedition.desktop" ];
			};
		};
	};
}
