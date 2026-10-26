# Local AI

The configuration uses three ordinary modules, without custom runtime scripts:

- `strata.nix`: the official Strata CUDA container, started by llama-swap when a request arrives at `127.0.0.1:8082`.
- `opencode.nix`: OpenCode's local model and the official Brave Search MCP server.
- `dictation.nix`: local Parakeet (ONNX) dictation in your Plasma session.

`default.nix` imports those modules. Edit `models.nix` to change the Qwen selection/context/output limit or the pinned Parakeet model files; the Voxtype on-screen panel's Quickshell files are pinned in `dictation.nix`. OpenCode's input budget is calculated from context minus output. Qwen's family, quantization and server name remain explicit; Strata supplies the corresponding model download metadata. Each Parakeet file is pinned by checksum.

## Model and memory

Qwen3.8 Flash Next **IQ3_XXS**, 131,072-token context, one concurrent request. OpenCode reserves 16,384 tokens for output and advertises 114,688 tokens of input.

`vram-reserve-mib=2048` asks Strata to keep 2,048 MiB of headroom on the 24,564 MiB card. The reserve is evaluated against currently free VRAM and is an engine allocation policy, not a driver-enforced quota: it cannot pin a fixed ceiling for inference while other GPU users are active, so it is set low and actual usage is verified with `nvidia-smi`.

`resident-experts=true` keeps the experts not resident on the GPU in RAM rather than retaining a full duplicate. The container has a **40 GiB RAM limit and no additional swap allowance**, sized to hold the model plus the 128K-context int8 KV cache (about 13 KB/token, up to roughly 1.7 GiB), leaving roughly 12 GiB for the VM on top of the desktop. The limit protects host memory, but is not proof the model fits: confirm peak usage with your real workload. If it runs out of memory, try a 64K context first and update OpenCode's limits to match.

llama-swap starts the container on demand and requests shutdown after **120 seconds without active requests**. Shutdown can take additional time; the container has a 120-second grace period. Model files remain in `/var/lib/strata` for reuse.

Strata follows `latest-cuda13` with `--pull=always`: each container start checks the registry for a newer image. Brave MCP follows npm's `@latest` when its process starts. Neither updates a running process. These applications can change independently of a NixOS rebuild, and rolling back NixOS does not pin them to an earlier release. Strata startup requires registry access even when an image is cached. Nix-managed packages still update only when you update the flake inputs and rebuild; no automatic system upgrade is configured.

The first request pulls the image and downloads/prepares the selected model; allow roughly **120 GB of disk space** and a potentially long first start. Model loading on later requests is still a cold start, not instantaneous.

The API binds only to localhost. `strata-local-only` is a public local placeholder shared between the client and container, not a secret suitable for remote access. Brave searches leave the machine; inference and dictation are local.

## First use

1. Add the new files to Git before a Git-based flake rebuild. Build and switch normally, then log out and in so the session environment and the `ydotool` and `input` groups take effect.
2. Obtain a [Brave Search API key](https://api-dashboard.search.brave.com/). Create `~/.config/opencode` with mode `0700`, put the key alone in `~/.config/opencode/brave-api-key`, and set that file to mode `0600`. Do not put the key in this repository or in a Nix string.
3. Run `opencode`. The model is `strata/qwen-flash`; its first request triggers Strata startup. Brave MCP is resolved by `npx` using `@latest`. Brave will report a connection error until its key file exists; restart OpenCode after creating it.
4. Dictation is push-to-talk: hold **Right Alt**, speak, and release the key to end the recording; the text is typed a fraction of a second later. Say **submit** as the last words before you let go and the word is dropped from the transcript and Enter is pressed for you, which is what sends the prompt. Omit it and the text just sits there for you to review. A waveform bar rises at the bottom-centre of the screen while the key is held, with a quiet cue at start and stop; nothing is typed while the key is held. The **Dictation** application remains as a fallback if you ever want hands-free sessions: assign it in Plasma's shortcut settings (or bind any shortcut to `voxtype record toggle`) and it starts on the first press and stops on the second.

**Dictation engine.** Voxtype is the ONNX build, running NVIDIA **Parakeet TDT 0.6B v3** (English-only) on the CPU through ONNX Runtime across all cores: the pinned nixpkgs has no CUDA build of Voxtype, `voxtype-hip` is AMD-only, and the card is already committed to Strata. The quantised int8 export is pinned file by file in `models.nix` and fetched into the Nix store during the build (**670 MB**) so the model survives this machine's wipe-on-reboot home. Measured here: an 11-second clip transcribes in **0.23 s** and a 22-second clip in **0.46 s**, against **45 s** for the multilingual Whisper `small` model it replaced. The 0.9 s model load happens once, because the model is kept loaded between dictations, which costs roughly **1.2 GiB of resident RAM** outside the container's limit. Batch mode rather than streaming is what makes hold-and-release work: Voxtype force-promotes `push_to_talk` to `toggle` whenever the cache-aware streaming pipeline is on, because partials typed at the cursor clobber the held-key state on libinput-backed compositors and the release never fires. Voxtype uses your default microphone. Reading the hotkey needs membership in the keyboard-reading **`input`** group; `ydotool` supplies the virtual keyboard that types the text, with the clipboard as fallback.

**Dictation indicator and stop word.** Plasma has no microphone-in-use tray light: the upstream applet for one was proposed in 2019 and never merged. The indicator here is Voxtype's own on-screen panel, which is on by default but needs more than the pinned nixpkgs package carries. It renders through **Quickshell** (`pkgs.quickshell`, added to the service's `PATH`) because that is the only frontend Nixpkgs builds, and Quickshell loads a QML tree (`shell.qml` plus a shared module directory, 152 KB) that Nixpkgs does not install, so the tree is pinned at the matching upstream tag in `dictation.nix` and passed to the launcher through `VOXTYPE_OSD_QML_PATH`. The daemon supervises the plain `voxtype-osd` dispatcher and starts it without `--config`, so the frontend choice is repeated on the unit as `VOXTYPE_OSD_FRONTEND = quickshell`; without it the dispatcher prefers the GTK4 frontend Nixpkgs does not ship and logs `preferred frontend 'voxtype-osd-gtk4' not installed` on every start. Without the QML path the daemon tries to raise the panel, fails three times in a row, and gives up until the next recording. KWin implements `wlr-layer-shell`, so the panel is a normal overlay and it is only mapped while the daemon state is not `idle`. Nothing is typed while the key is held, so the panel plus a quiet start/stop cue (`audio.feedback.enabled = true`, theme `subtle`) is what tells you a session is live; set `audio.feedback.enabled = false` for silence, or `osd.enabled = false` to drop the panel. `voxtype status --follow --format json` is the same state feed the bar integrations use, for anything fancier.

The stop word is Voxtype's smart auto-submit: `text.smart_auto_submit = true` makes a trailing **submit** disappear from the transcript and presses Return instead, so the dictation is not merely typed but submitted. With push-to-talk the key release is what ends the recording, so say the word *before* you let go; it is what makes the line end where you meant it to. It only matches the last word, so a `submit` in mid-sentence survives, and `voxtype record start --no-smart-auto-submit` turns it off for one recording. Silence-based auto-stop is deliberately not configured: pausing mid-thought is normal, and a held key has to be released for the session to end. To throw a dictation away instead of typing it, add `cancel_key = "ESCAPE"` to the `[hotkey]` section.

## Checks

```console
systemctl status llama-swap
systemctl --user status voxtype
opencode mcp list
curl http://127.0.0.1:8082/v1/models
sudo docker stats strata-qwen
nvidia-smi
```

The model list alone does not load the model. After a real prompt finishes, leave it idle and confirm that `sudo docker ps` no longer lists `strata-qwen`. Check RAM/VRAM with the VM running before relying on the chosen budget.

`journalctl --user -u voxtype` should show `Listening for hotkey: RIGHTALT (hold to record, release to transcribe)` and a `Parakeet Tdt model loaded in 0.92s` line at session start. `ERROR Hotkey listener error: No keyboard device found in /dev/input/` means the `input` group has not taken effect yet, which is exactly what you get after a rebuild but before logging out and in; the daemon stays up and `voxtype record toggle` still works meanwhile. It should not show `OSD child exited 3 times within 5s`, which means the Quickshell QML tree or `qs` is missing from where the daemon can reach them.

The NixOS system build, llama-swap configuration validation, OpenCode configuration parsing, and the generated Voxtype configuration were all checked, and the pinned Parakeet model was loaded and transcribed with the built binary (11 seconds of audio in 0.23 s of inference, correct text), with `Listening for hotkey: RIGHTALT` accepted by the daemon. Holding Right Alt in a live Plasma session, `ydotool` typing into it, Strata idle shutdown, and Brave search still need runtime checks after activation and a fresh login; privileged Docker access and the Brave key were not available during configuration.

Restic currently includes `/persist`, so the persisted model/container files will also enter backups. No backup exclusions were added as part of this setup.

References: [Strata containers](https://github.com/Niko1221/Strata/blob/v0.2.3/docs/DOCKER.md), [Strata memory modes](https://github.com/Niko1221/Strata/blob/main/docs/MODELS.md), [llama-swap configuration](https://github.com/mostlygeek/llama-swap/blob/main/docs/config.example.yaml), [OpenCode MCP](https://opencode.ai/docs/mcp-servers/), [Brave MCP](https://github.com/brave/brave-search-mcp-server), [Voxtype](https://github.com/peteonrails/voxtype/blob/v1.1.1/docs/USER_MANUAL.md), [Voxtype hotkey and Parakeet notes](https://github.com/peteonrails/voxtype/blob/v1.1.1/docs/CONFIGURATION.md), [Voxtype OSD styles](https://github.com/peteonrails/voxtype/blob/v1.1.1/quickshell/README.md), [Quickshell](https://quickshell.org), [Parakeet TDT 0.6B v3 ONNX export](https://huggingface.co/istupakov/parakeet-tdt-0.6b-v3-onnx).
