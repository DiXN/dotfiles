FLAKE="${FLAKE:-$(git rev-parse --show-toplevel)/linux/nix}"
TARGET="${TARGET:-mk}"
export NIX_CONFIG="accept-flake-config = true"
VM_DIR=/mnt/x/vm
MACH=/var/lib/machines/mk-nix-sys
GCROOT="$HOME/.cache/mk-nix-sys-toplevel"
do_import() {
  mkdir -p "$(dirname "$GCROOT")"
  TOPLEVEL=$(nix build --print-out-paths --out-link "$GCROOT" "$FLAKE#nixosConfigurations.nspawn.config.system.build.toplevel")
  sudo machinectl terminate mk-nix-sys 2>/dev/null || true
  sudo rm -rf "$MACH"
  sudo mkdir -p "$MACH"/sbin "$MACH"/etc "$MACH"/proc "$MACH"/sys "$MACH"/dev
  sudo chmod 755 /var/lib/machines
  sudo ln -sfn "$TOPLEVEL/init" "$MACH/sbin/init"
  sudo cp -f "$TOPLEVEL/etc/os-release" "$MACH/etc/os-release"
  echo "mk-nix-sys skeleton -> $TOPLEVEL (pinned at $GCROOT, store shared ro at boot)"
}
export NIX_SSHOPTS="-p 2222 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o PubkeyAuthentication=no -o PreferredAuthentications=password"
case "${1:-help}" in
  image)
    cd "$VM_DIR"
    rm -f mk.raw mk.qcow2
    script=$(nix build --print-out-paths --no-link \
      "$FLAKE#nixosConfigurations.$TARGET.config.system.build.diskoImagesScript")
    exec "$script"
    ;;
  vm)
    cd "$VM_DIR"
    IMG="${2:-mk.qcow2}"
    if [ ! -f "$IMG" ]; then
      echo "$IMG not found - build it first: nix run .#image"
      exit 1
    fi
    VARS="$(mktemp -d)/VARS.fd"
    install -m 600 "$OVMF_VARS" "$VARS"
    USB=()
    if [ "${YUBIKEY:-0}" = "1" ]; then
      entry=$(lsusb | grep -m1 'ID 1050:')
      bus=$(echo "$entry" | awk '{print $2}')
      dev=$(echo "$entry" | awk '{print $4}' | tr -d ':')
      USB=(-device usb-host,bus=xhci.0,hostbus="$bus",hostaddr="$dev")
    fi
    if [ -n "${WAYLAND_DISPLAY:-}" ] && [ "${SDLDRIVER:-wayland}" = "wayland" ]; then
      export SDL_VIDEODRIVER=wayland
    fi
    if [ "${SDL:-0}" = "1" ]; then
      DISP=(-display sdl,gl=on)
    else
      DISP=(-display gtk,gl=on,grab-on-hover=on)
    fi
    if [ "${VENUS:-1}" = "1" ]; then
      GPU=(-device virtio-vga-gl,hostmem=8G,venus=true,blob=true)
    else
      GPU=(-device virtio-vga-gl)
    fi
    export GBM_BACKENDS_PATH="$MESA/lib/gbm"
    export LIBGL_DRIVERS_PATH="$MESA/lib/dri"
    export __EGL_VENDOR_LIBRARY_FILENAMES="$MESA/share/glvnd/egl_vendor.d/50_mesa.json"
    exec qemu-system-x86_64 \
      -enable-kvm -cpu host -smp 8 -m 8G \
      -device virtio-rng-pci \
      -device qemu-xhci,id=xhci \
      "${DISP[@]}" \
      "${GPU[@]}" \
      -drive if=pflash,format=raw,readonly=on,file="$OVMF_CODE" \
      -drive if=pflash,format=raw,file="$VARS" \
      -drive if=virtio,format=qcow2,file="$IMG" \
      -device virtio-net-pci,netdev=net0 -netdev user,id=net0,hostfwd=tcp::2222-:22 \
      -audiodev pipewire,id=snd0 -device intel-hda -device hda-output,audiodev=snd0 \
      "${USB[@]}"
    ;;
  switch|test|boot)
    exec sshpass -p mk \
      nixos-rebuild "$1" --flake "$FLAKE#$TARGET" \
      --target-host mk@localhost --use-remote-sudo
    ;;
  foreign)
    # Bootstrap a foreign-distro (Arch) user for homeConfigurations.<user>.
    # HM_USER=mk selects the user (default: mk-nix). Idempotent.
    FUSER="${HM_USER:-mk-nix}"
    sudo pacman -S --needed --noconfirm nix
    sudo systemctl enable --now nix-daemon.service
    sudo mkdir -p /etc/nix
    grep -q "experimental-features" /etc/nix/nix.conf 2>/dev/null \
      || echo "experimental-features = nix-command flakes" | sudo tee -a /etc/nix/nix.conf >/dev/null
    RESTART=no
    if grep -q "^trusted-users" /etc/nix/nix.conf 2>/dev/null; then
      if ! grep -q "^trusted-users.*$FUSER" /etc/nix/nix.conf; then
        sudo sed -i "s/^trusted-users.*/& $FUSER/" /etc/nix/nix.conf
        RESTART=yes
      fi
    else
      echo "trusted-users = root $FUSER" | sudo tee -a /etc/nix/nix.conf >/dev/null
      RESTART=yes
    fi
    [ "$RESTART" = yes ] && sudo systemctl restart nix-daemon.service
    id "$FUSER" &>/dev/null || sudo useradd -m "$FUSER"
    sudo loginctl enable-linger "$FUSER" || true
    sudo -u "$FUSER" sh -c 'grep -qs "hm-session-vars" ~/.profile || printf "%s\n" "" "# nix home-manager session env" "if [ -f \"\$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh\" ]; then" "  . \"\$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh\"" "fi" >> ~/.profile'
    NIXGL="${HM_NIXGL:-}"
    if [ -z "$NIXGL" ]; then
      NIXGL=nixGLIntel
      lspci 2>/dev/null | grep -qi nvidia && NIXGL=nixGLNvidia
    fi
    sudo -u "$FUSER" -i env \
      HM_NIXGL="$NIXGL" NIX_CONFIG="accept-flake-config = true" \
      "$(command -v nix)" run github:nix-community/home-manager/master -- switch \
      --impure --flake "path:$FLAKE#$FUSER" -b backup
    ZSHBIN="/home/$FUSER/.nix-profile/bin/zsh"
    if [ -x "$ZSHBIN" ]; then
      grep -qs "$ZSHBIN" /etc/shells || echo "$ZSHBIN" | sudo tee -a /etc/shells >/dev/null
      sudo chsh -s "$ZSHBIN" "$FUSER"
    fi
    echo "done: $FUSER bootstrapped from $FLAKE#$FUSER"
    ;;
  nspawn-import)
    do_import
    ;;
  nspawn)
    imported=0
    if [ "${REBUILD:-0}" = 1 ] || [ ! -L "$MACH/sbin/init" ] || [ ! -e "$GCROOT" ]; then
      do_import
      imported=1
    else
      TOPLEVEL=$(readlink "$MACH/sbin/init"); TOPLEVEL="${TOPLEVEL%/init}"
      if [ ! -e "$TOPLEVEL/init" ]; then
        do_import
        imported=1
      fi
    fi
    [ "$imported" = 1 ] || [ -d "$MACH" ] || { echo "no machine - run: nix run .# -- nspawn-import"; exit 1; }
    command -v systemd-nspawn >/dev/null || { echo "missing systemd-nspawn (systemd-container)"; exit 1; }
    CHOME=/home/mk # guest home, must match users.users.mk.home in targets/nspawn.nix
    # bind ro|rw <host-path> [guest-path]: append unless the host path is missing.
    # Returns 1 when skipped - always guard it (set -e): `bind ... || true`, `if bind ...`.
    bind() {
      local dst="${3:-$2}"
      [ -e "$2" ] || return 1
      if [ "$1" = ro ]; then BINDS+=(--bind-ro="$2:$dst"); else BINDS+=(--bind="$2:$dst"); fi
    }
    # hbind ro|rw <path-under-$HOME>: share ~/<path> into the guest's home, skip when absent.
    hbind() { bind "$1" "$HOME/$2" "$CHOME/$2"; }
    # --- base: store, GPU/input, boot ttys, shm (required, nspawn fails when missing) ---
    BINDS=(--bind-ro=/nix --bind=/dev/dri --bind=/dev/input --bind=/dev/tty0 --bind=/dev/tty12)
    BINDS+=(--bind=/dev/shm)
    # --- audio + host dbus (required, remapped into the guest) ---
    BINDS+=(--bind-ro=/run/user/1000/pipewire-0:/run/pw-host/pipewire-0 --bind-ro=/run/user/1000/pulse:/run/pw-host/pulse)
    BINDS+=(--bind-ro=/run/dbus/system_bus_socket:/run/host/system_bus_socket)
    PROPS=(--property=DeviceAllow=char-drm --property=DeviceAllow=char-input
           --capability=CAP_SYS_TTY_CONFIG --capability=CAP_NET_ADMIN --capability=CAP_IPC_LOCK
           --system-call-filter=sendmsg --system-call-filter=recvmsg)
    # --- YubiKey CCID: share host pcscd socket (slot needs no PIN/touch) ---
    bind rw /run/pcscd/pcscd.comm || echo "no host pcscd socket - YubiKey/sops unavailable in container" >&2
    if ! lsusb 2>/dev/null | grep -q 'ID 1050:'; then
      echo "no YubiKey on host USB - sops secrets will fail to decrypt" >&2
    fi
    # --- YubiKey HID (OTP/FIDO): stable by-id nodes, resolved at launch ---
    seen=""
    for h in /dev/input/by-id/usb-Yubico_YubiKey*-hidraw /dev/input/by-id/usb-Yubico_YubiKey*-fido; do
      [ -e "$h" ] || continue
      node=$(readlink -f "$h")
      case " $seen " in *" $node "*) continue;; esac
      seen="$seen $node"
      bind rw "$node" || continue
      PROPS+=(--property="DeviceAllow=$node rwm")
    done
    # --- bulk media mounts (same path, skipped when absent) ---
    for m in /mnt/q /mnt/x; do bind rw "$m" || true; done
    # --- gaming: wine prefixes (rw, guest sees the same ~/ layout) ---
    for p in .wine .proton .winef3 Games; do hbind rw "$p" || true; done
    # --- gaming: launcher data (game lists, custom runners) ---
    for p in .local/share/faugus-launcher .local/share/Steam/compatibilitytools.d \
             .local/share/pluto .local/share/lutris .local/share/rockstar-games-launcher; do
      hbind rw "$p" || true
    done
    SROOT=$HOME/.local/share/Steam
    case "${STEAM:-rw-client}" in
      ro-games) # fresh login every boot, game payloads ro
        if hbind ro .local/share/Steam/steamapps/common; then
          hbind ro .local/share/Steam/libraryfolders.vdf || true
          for m in "$SROOT"/steamapps/*.acf; do
            [ -f "$m" ] || continue
            BINDS+=(--bind-ro="$m:$CHOME/.local/share/Steam/steamapps/$(basename "$m")")
          done
        else
          echo "no host Steam library found - starting isolated" >&2
        fi
        ;;
      rw-client) # login persists, game payloads stay ro
        if hbind rw .local/share/Steam; then
          hbind ro .local/share/Steam/steamapps/common || true
        else
          echo "no host Steam dir found - starting isolated" >&2
        fi
        ;;
      full) # whole Steam tree rw - can overwrite your install
        hbind rw .local/share/Steam || echo "no host Steam dir found - starting isolated" >&2
        ;;
    esac
    exec sudo SYSTEMD_NSPAWN_API_VFS_WRITABLE=1 systemd-nspawn --machine=mk-nix-sys -bD "$MACH" --ephemeral "${BINDS[@]}" "${PROPS[@]}"
    ;;
  nspawn-shell)
    exec sudo machinectl shell mk-nix-sys
    ;;
  install)
    dev=${2:?usage: nix run .# -- install /dev/sdX}
    [ -b "$dev" ] || { echo "not a block device: $dev"; exit 1; }
    echo "WILL DESTROY ALL DATA on $dev"
    read -rp "type $(basename "$dev") to confirm: " a
    [ "$a" = "$(basename "$dev")" ] || exit 1
    sudo env NIX_CONFIG="accept-flake-config = true" "$(command -v disko-install)" --flake "$FLAKE#$TARGET" --disk my-disk "$dev"
    ;;
  usb)
    dev=${2:?usage: nix run .# -- usb /dev/sdX}
    [ -b "$dev" ] || { echo "not a block device: $dev"; exit 1; }
    img="$VM_DIR/mk.qcow2"
    [ -f "$img" ] || img="$VM_DIR/mk.raw"
    [ -f "$img" ] || { echo "no image - run: nix run .# -- image"; exit 1; }
    need=$(qemu-img info --output=json "$img" | jq -r '."virtual-size"')
    have=$(lsblk -b -n -o SIZE "$dev")
    [ "$have" -ge "$need" ] || { echo "stick too small: $(numfmt --to=iec "$have") < $(numfmt --to=iec "$need")"; exit 1; }
    echo "WILL OVERWRITE $dev ($(numfmt --to=iec "$have")) with $img (virtual $(numfmt --to=iec "$need"))"
    read -rp "type $(basename "$dev") to confirm: " a
    [ "$a" = "$(basename "$dev")" ] || exit 1
    sudo "$(command -v qemu-img)" convert -O raw "$img" "$dev"
    ;;
  clean)
    pkill -9 -f 'qemu-system-x86_64.*mk\.(raw|qcow2)' || true
    rm -f "$VM_DIR"/VARS.fd "$VM_DIR"/qemu-*.pid
    echo cleaned
    ;;
  *)
    cat <<'USAGE'
usage: nix run .# -- <command>
  image            rebuild pristine mk.qcow2 (wipes the VM disk)
  vm               boot the VM (prefix YUBIKEY=1 for key passthrough)
  switch|test|boot fast rebuild into the running VM (test = reboot reverts)
  nspawn-import    rebuild nspawn skeleton mk-nix-sys (shares host /nix, no copy)
  nspawn           boot mk-nix-sys ephemeral with GPU + display/audio passthrough
           (auto-imports when missing/stale, REBUILD=1 forces;
           STEAM=isolated|ro-games|rw-client|full, default rw-client)
  nspawn-shell     open shell in running mk-nix-sys
  foreign          bootstrap foreign-distro user for homeConfigurations.<user>
           (HM_USER=mk selects user, default mk-nix; HM_NIXGL overrides GPU detect)
  install <dev>    disko-format + nixos-install onto a device
  usb <dev>        write the image onto a device (raw convert; >= 24G)
  clean            kill stray qemu, remove VARS/pid files

TARGET=<name> selects targets/<name>.nix (default: mk)
USAGE
    ;;
esac
