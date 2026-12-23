# Dotfiles

## Prerequisites
* [Installed Arch Linux](https://github.com/dmitana/dotfiles-test/wiki/Arch-Linux-Setup) 

## Installation
1. Add the `.dots` directory and the private config directories to the `.gitignore` file.
```bash
$ printf '%s\n' '.dots' '.config/claude/' '.config/awesome/' '.config/awesome-worktrees/' >> .gitignore
```
`.config/claude` and `.config/awesome` are ignored here because each is tracked by a separate **private** repo — see steps 9 and 10.

2. Clone the repo.
```bash
# SSH
$ git clone --bare git@github.com:dmitana/dotfiles.git $HOME/.dots

# HTTPS
$ git clone --bare https://github.com/dmitana/dotfiles.git $HOME/.dots
```

3. Restart shell or define the alias in the current shell scope.
```bash
$ alias dots='/usr/bin/git --git-dir=$HOME/.dots/ --work-tree=$HOME'

# Add fetch line if you want behaviour as with a non-bare repository clone.
$ dots config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
```

4. Checkout the actual content from the bare repository to your `$HOME`. `$HOME` folder might already have some stock configuration files which would be overwritten by Git (e.g. `.vimrc`, `.zshrc`, ...).
```bash
# Back up the files if you care about them
$ mkdir -p .dots_backup && \
dots checkout 2>&1 | egrep "\s+\." | awk {'print $1'} | \
xargs -I{} mv {} .dots-backup/{}

# Remove them if you don't care
$ dots checkout 2>&1 | egrep "\s+\." | awk {'print $1'} | \
xargs -I{} rm {}

# Checkout the actual content
$ dots checkout
```

5. Set the flag `showUntrackedFiles` to `no` on this specific (local) repository.
```bash
$ dots config --local status.showUntrackedFiles no
```

6. Install [zsh](.config/zsh).

7. Install [powerline](https://github.com/powerline/powerline) for tmux (based on [this answer](https://askubuntu.com/questions/283908/how-can-i-install-and-use-powerline-plugin) and [doc](https://powerline.readthedocs.io/en/latest/overview.html)). Quick install (when fonts are already installed).
```bash
# Ach
$ yay -S powerline powerline-fonts

# Ubuntu
$ sudo apt install powerline

# Python
$ pip install --user powerline-status
```

8. Install [nvim](.config/nvim).

9. Install the private [Claude Code](https://claude.com/claude-code) configuration. It lives in a
separate **private** repo (`dmitana/dotfiles-claude`) because it holds personal preferences and
client-specific skills. `$CLAUDE_CONFIG_DIR` is already set to `~/.config/claude` by
[`.config/zsh/.zshrc`](.config/zsh/.zshrc), so the config lands where Claude Code looks for it.
```bash
$ dots-claude-install
```
The script is idempotent — re-run it any time to pull updates. It handles a fresh machine, a
directory where Claude Code has already written state, and an existing clone. If you don't have
access to the private repo it prints a warning and exits successfully, so this repo stays usable
by anyone.

For a second claude.ai account, `dots-claude-second` builds `~/.config/claude-2` from symlinks
to `~/.config/claude`, so both accounts share sessions and config; only the login and
account-bound state stay separate. Start it with the `claude2` alias and `/login` once. Details
are in the README of the private repo.
```bash
$ dots-claude-second
```

10. Install the private [AwesomeWM](https://awesomewm.org/) configuration. It lives in a separate
**private** repo (`dmitana/dotfiles-awesome`) so it can use a normal git workflow (branches,
worktrees, hooks) that a bare `$HOME` repo cannot offer. Run this before the *Optional* section —
the SDDM step copies wallpapers from `~/.config/awesome/theme/wallpapers/`.
```bash
$ dots-awesome-install
```
Same behaviour as `dots-claude-install`: idempotent, adopts an existing directory, and soft-fails
without access to the private repo. Runtime dependencies are listed in the repo's README.

The look of [picom](https://github.com/yshui/picom) (blur, shadows, corners, opacity rules,
window types, fading) lives in the AwesomeWM repo as well: [`.config/picom/picom.conf`](.config/picom/picom.conf)
keeps only the machine settings (backend, vsync, ...) and includes `rice.conf`, a symlink to the
AwesomeWM repo's `picom/rice.conf`. picom refuses to start while that file is missing, so create
the link right after the install:
```bash
$ cd ~/.config/awesome && go-task picom:link
```

### Optional
1. Use the predefined configurations for `X server`, `Udev rules` and `SDDM`.
```bash
# Monitor and X input configuration
$ sudo ln -s ~/etc/xorg/10-monitor.conf /etc/X11/xorg.conf.d/10-monitor.conf
$ sudo ln -s ~/etc/xorg/40-libinput.conf /etc/X11/xorg.conf.d/40-libinput.conf

# Udev rules configuration
$ sudo cp ~/etc/udev/10-ambilight.rules /etc/udev/rules.d/10-ambilight.rules
$ sudo ln -s ~/etc/udev/99-udisks2.rules /etc/udev/rules.d/99-udisks2.rules
$ sudo ln -s ~/etc/tmpfiles/media.conf /etc/tmpfiles.d/media.conf # set mount directory to the /media/$USER instead of /run/media/$USER

# TLP battery profile (see the wiki, "Power management"); copied, tlp.service cannot read /home
$ sudo install -m644 ~/etc/tlp/50-battery.conf /etc/tlp.d/50-battery.conf

# SDDM configuration
$ sudo mkdir /etc/sddm.conf.d
$ sudo cp ~/etc/sddm/general.conf /etc/sddm.conf.d/general.conf
$ sudo ln -s ~/etc/sddm/xorg.conf /etc/sddm.conf.d/xorg.conf
$ sudo ln -s ~/etc/sddm/theme.conf /etc/sddm.conf.d/theme.conf
$ sudo cp ~/.config/awesome/theme/wallpapers/* /usr/share/sddm/themes/Sugar-Candy/Backgrounds # Copy custom wallpapers
$ sudo cp ~/etc/sddm/themes/Sugar-Candy/theme.conf.user /usr/share/sddm/themes/Sugar-Candy/theme.conf.user
$ sudo ln -sf ~/etc/sddm/scripts/Xsetup /usr/share/sddm/scripts/Xsetup
```
`Xsetup` runs the 3200x2000 internal panel at a 1600x1000 mode that the GPU panel fitter
(`scaling mode`) scales up; the modes come from `~/.local/bin/panel-modes`, and `panel-refresh`
switches between `1600x1000_165` (AC) and `1600x1000_60` (battery). Never scale with
`xrandr --scale`: a transform on any output makes X fall back to a software cursor on every
monitor, and that cursor flickers under picom.
