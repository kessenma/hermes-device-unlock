#!/bin/zsh
# Install hermes-device-unlock: link the scripts into ~/bin, install macvnc (pinned),
# and optionally the Hermes skill. Safe to re-run.
#
#   ./install.sh            # scripts + macvnc
#   ./install.sh --skill    # also copy the skill into ~/.hermes/skills
set -eu
REPO=${0:A:h}
MACVNC_REF=7385d6c6105b9565889d95d2cf3a5e606e70ee9d   # reviewed commit of github.com/bouk/macvnc

mkdir -p ~/bin
for f in $REPO/bin/*; do
  chmod +x $f
  ln -sf $f ~/bin/${f:t}
  echo "linked ~/bin/${f:t}"
done
[[ :$PATH: == *:$HOME/bin:* ]] || echo "note: ~/bin isn't on your PATH; add it in ~/.zshrc"

if command -v uv >/dev/null; then
  uv tool install --force "git+https://github.com/bouk/macvnc@$MACVNC_REF"
else
  echo "uv not found: install it (brew install uv), then re-run for the Mac unlock" >&2
fi

if [[ ${1:-} == --skill ]]; then
  dest=${HERMES_HOME:-$HOME/.hermes}/skills/device-unlock
  mkdir -p $dest && cp $REPO/skill/device-unlock/SKILL.md $dest/
  echo "skill installed: $dest"
fi

cat <<EOF

Next steps (see README.md):
  Mac:      turn on Screen Sharing (your account only), then
            security add-generic-password -a \$(id -un) -s hermes-screen-unlock -T /usr/bin/security -w
            sudo hermes-screen-firewall          # Screen Sharing: localhost only
  Android:  enable USB debugging, plug in, accept the prompt, then
            security add-generic-password -a <serial from 'adb devices'> -s hermes-android-pin -T /usr/bin/security -w
EOF
