# Bazzite dwm-tudor (NVIDIA)

#### ***WARNING!*** - This configuration is currently alpha and mostly not stable. Not recommended for daily use. Bugs will be fixed in future releases.

Custom bootc image based on Bazzite NVIDIA with the upstream [dwm-tudor](https://github.com/tudorioan1/dwm-tudor) desktop installed as an X11 session.

## Important architecture notes

- The default base is `ghcr.io/ublue-os/bazzite-nvidia-open:stable` for Turing and newer NVIDIA GPUs (GTX 16-series and RTX).
- For Maxwell, Pascal, or Volta NVIDIA GPUs (for example GTX 900/10-series or Titan V), select the **legacy** option in the `Build and publish Bazzite dwm-tudor` workflow. That uses `ghcr.io/ublue-os/bazzite-nvidia:stable`.
- Bazzite 44 uses Plasma Login Manager. This image installs SDDM with an X11 greeter and makes it the display manager, because dwm is an X11 session. **dwm** is preselected on first boot; Plasma stays installed and can be chosen from the session menu.
- The installer may sit on `Deploying image: layers already present: 0; layers needed: ...` for a long time without any visible progress.
- dwm-tudor is X11-only; this image installs Xorg and the X session entry. It does not provide a Wayland dwm session.
- The image build downloads the selected `dwm-tudor` ref at build time. For reproducible builds, set `dwm_ref` to a specific upstream tag or commit SHA in the workflow input.

## What is included

The build script installs and compiles the upstream dwm fork using its Makefile. That installs:

- patched `dwm`, `dwm-lock`, `dwm-session`, and the SDDM X session entry;
- upstream configuration trees, helper scripts, Polybar/Rofi/Dunst/Picom configurations and theme files;
- default dotfiles into `/etc/skel`, so newly created users receive the dwm-tudor configuration;
- Polybar, Rofi, Picom, Dunst, Alacritty, Thunar, GTK Control Center dependencies, Xorg, Nerd Fonts and the upstream wallpaper collection;
- `xprintidle` for the upstream idle/sleep integration when its source build succeeds.

The Fedora installer is **not** executed. Its package list and font/wallpaper setup are adapted into an image build. No `sudo dnf`, interactive prompts, per-user `chown`, or display-manager auto-detection is run in the image build.

## Create your repository

1. Create a new **public or private** GitHub repository named `bazzite-dwm-tudor`.
2. Copy the contents of this folder to the repository's root and push to the `main` branch.
3. In the repository, open **Settings → Actions → General** and allow GitHub Actions to run. The default `GITHUB_TOKEN` should have read/write access to packages; check **Workflow permissions** if the push to GHCR is denied.
4. Generate a passwordless Cosign key pair on a trusted machine:

   ```bash
   COSIGN_PASSWORD="" cosign generate-key-pair
   ```

5. Add the contents of `cosign.key` as a GitHub Actions repository secret named `SIGNING_SECRET`. Keep `cosign.key` private and never commit it. The public key `cosign.pub` can be kept separately for image verification.
6. If your card is legacy, add a repository variable under **Settings → Secrets and variables → Actions → Variables** named `NVIDIA_VARIANT` with value `legacy`. The default is `open`. Manual workflow input overrides the variable for that run; the variable keeps scheduled and push builds on the same driver family.
7. Run **Actions → Build and publish Bazzite dwm-tudor → Run workflow**. Choose `open` for Turing+ or `legacy` for Maxwell/Pascal/Volta. Leave `dwm_ref` as `main` initially.
8. When the image build and signing finish, run **Actions → Build installable ISO → Run workflow**. The resulting ISO and checksums are uploaded as a workflow artifact.

## Install without the ISO

On an existing Bazzite KDE install (`bazzite-nvidia-open` for Turing and newer), with the GHCR package set to public:

```bash
sudo bootc switch ghcr.io/OWNER/bazzite-dwm-tudor:latest
systemctl reboot
```

`/etc/skel` only applies to new users, so create a new user for dwm-tudor. `sudo bootc rollback` returns to the previous system.

## Build outputs

The image is published at:

```text
ghcr.io/OWNER/REPOSITORY:latest
```

The ISO artifact is named `bazzite-dwm-tudor-anaconda-iso`.

## Local syntax checks

```bash
bash -n build_files/build.sh
```

A full image build needs Podman/Buildah, network access, and the selected Bazzite NVIDIA base image. The ISO workflow follows the current Universal Blue image-template `bootc-image-builder` Anaconda ISO pipeline. OSBuild now documents `anaconda-iso` as a compatibility type and recommends the newer `bootc-installer` / generic-ISO path for new pipelines; this workflow mirrors the template's current Action for a simpler first build.

## Caveats / next iteration

- This is a starter repository, not a verified prebuilt image. The first GitHub Actions run is the integration test. Package availability can change between Bazzite/Fedora streams; the build will fail loudly for required packages.
- `dwm-tudor`'s own update command assumes a conventional mutable development workflow. The OS image remains immutable; update the image by rebuilding and switching to the newly published image rather than running arbitrary system-wide `make install` commands on the deployed host.
- GTK theme choices such as Materia and Bibata, the optional `nwg-look` COPR integration, browser selection, and the separate `mybash` prompt are intentionally not installed automatically; they are optional parts of the upstream Fedora installer's interactive post-install flow.
- If you want Plasma packages completely removed rather than just using dwm as the session, treat that as a separate image-hardening step and test it in a VM first. The default Bazzite image is designed around KDE and this starter avoids removing core desktop packages.

## Upstream references

- [dwm-tudor](https://github.com/tudorioan1/dwm-tudor)
- [Universal Blue image-template](https://github.com/ublue-os/image-template)
- [Bazzite NVIDIA image variants](https://docs.bazzite.gg/General/FAQ/)

- The dwm-tudor source is cloned from https://github.com/tudorioan1/dwm-tudor at build time and remains subject to its upstream license. Bazzite and Universal Blue components retain their respective upstream licenses.
