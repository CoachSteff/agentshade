# Demo video

Records the public app in a throwaway macOS 15 VM (Tart) and cuts the film, the 10 s loop, the README's GIF and the poster. Only made-up agents and a made-up vault appear; `demo-agents` refuses to run outside that VM. Everything on screen is a real recording at real speed; captions, zooms and cuts are added in the edit.

Set `WORK` to a folder outside the repository first: takes, binaries, contact sheets and the VM token go there.

1. **New VM.** Take the lock `/tmp/tart-vm.lock`. `tart clone ghcr.io/cirruslabs/macos-sequoia-vanilla:latest agentshade-b033`, then `tart set agentshade-b033 --random-mac --cpu 8 --memory 12288 --display 2880x1620px@218 --no-display-refit` (clones share a MAC address, and with it an IP address, unless you change it).
2. **Prepare.** `boot.sh` without its token check fails until `g.sh adopt` has marked the VM, so on the first boot run `tart run` by hand, `g.sh adopt`, `build-tools.sh`, then in the guest `zsh /tmp/guest-setup.sh; ~/demo/mode; zsh /tmp/guest-install.sh`, and shut it down. From then on use `boot.sh`.
3. **Allow the recorder.** In the guest's System Settings › Privacy & Security, add `/Applications/Stage.app` under Screen Recording and under Accessibility, driving the VM with `v.sh` (`v.sh "move x y .4" click "shot out.png"`). Rebuilding Stage voids the grant. The first recording also asks once to bypass the window picker: Allow.
4. **First open.** `open /Applications/Agentshade.app` in the guest and choose Open in the Gatekeeper dialog. After a new release: `guest-install.sh` again.
5. **Record.** `record.sh a A1` and `record.sh b B1` at Retina, then `~/demo/mode 1` in the guest, restart the VM, and `record.sh c C1`. What happens when is in `scenes/`. Scene c (Explore) needs the display at 1x: at Retina, macOS 15 in the VM left one or two texts of a detail panel empty in every take (1.8.0 and 1.9.0: an amount, a label or a time); at 1x all of them were there. To keep the clock on screen in step, give the second of b and c the start time of the first: `record.sh c C1 122223382026.38`.
6. **Edit.** `publish.sh A1 B1 C1` writes `website/media/` and `docs/images/agentshade-demo.gif` and makes contact sheets in `$WORK`; look at every frame. The cut points come from the takes' own logs. `edit.py A1 B1 C1 draft.mp4 --draft` is the quick version.
7. **Check the page.** `node webcheck.mjs <folder>`.
