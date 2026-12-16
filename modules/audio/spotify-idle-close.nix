{ ... }:
{
  flake.modules.nixos.spotify-idle-close =
    { pkgs, ... }:
    let
      swapLimitSeconds = 5 * 60;
      idleLimitSeconds = 15 * 60;
      pollIntervalSeconds = 30;

      spotifyIdleClose = pkgs.writeShellApplication {
        name = "spotify-idle-close";
        runtimeInputs = with pkgs; [
          coreutils
          gawk
          procps
          pulseaudio
          systemd
        ];
        text = ''
          # Watch Spotify's audio stream while it is running:
          #   - after 5 minutes without playing audio, proactively reclaim its
          #     cgroup memory with swappiness=max to move anon pages to swap
          #   - after 15 minutes without playing audio, close Spotify
          # "Playing audio" means Spotify owns an uncorked PipeWire/PulseAudio
          # playback stream. Closing asks Spotify to quit over MPRIS and falls
          # back to terminating its processes.

          swap_limit="''${SPOTIFY_IDLE_SWAP_SECONDS:-${toString swapLimitSeconds}}"
          idle_limit="''${SPOTIFY_IDLE_LIMIT_SECONDS:-${toString idleLimitSeconds}}"
          poll_interval="''${SPOTIFY_IDLE_POLL_SECONDS:-${toString pollIntervalSeconds}}"
          mpris_name="org.mpris.MediaPlayer2.spotify"
          mpris_path="/org/mpris/MediaPlayer2"
          spotify_pattern='/share/spotify/(\.spotify-wrapped|spotify)'
          my_uid="$(id -u)"

          idle_since=""
          swapped=0
          last_state=""

          log() {
            printf '[spotify-idle-close] %s\n' "$*"
          }

          spotify_running() {
            busctl --user list --no-legend 2>/dev/null \
              | awk -v name="$mpris_name" '$1 == name { found = 1 } END { exit !found }' \
              || pgrep -u "$my_uid" -f "$spotify_pattern" >/dev/null 2>&1
          }

          # Return 0 if Spotify is playing audio, 1 if not, 2 if the audio
          # server could not be queried.
          spotify_playing() {
            local inputs
            inputs="$(pactl list sink-inputs 2>/dev/null)" || return 2

            printf '%s\n' "$inputs" | awk '
              function flush() {
                if (in_block && is_spotify && !corked) { active = 1 }
                in_block = 0
                is_spotify = 0
                corked = 1
              }
              /^Sink Input #/ { flush(); in_block = 1; next }
              /^[[:space:]]*Corked: no[[:space:]]*$/ { corked = 0 }
              /^[[:space:]]*Corked: yes[[:space:]]*$/ { corked = 1 }
              /^[[:space:]]*(application\.name|application\.process\.binary) = "/ {
                line = tolower($0)
                if (line ~ /spotify/) { is_spotify = 1 }
              }
              END { flush(); exit(active ? 0 : 1) }
            '
          }

          swap_out_spotify() {
            local pids pid cgroup cgdir current before_swap after_swap
            local before_mem after_mem seen_cgroups="" acted=0

            pids="$(pgrep -u "$my_uid" -f "$spotify_pattern" 2>/dev/null || true)"
            if [ -z "$pids" ]; then
              log "no Spotify processes found to swap out"
              return 0
            fi

            while IFS= read -r pid; do
              [ -n "$pid" ] || continue
              [ -r "/proc/$pid/cgroup" ] || continue

              cgroup="$(cat "/proc/$pid/cgroup" 2>/dev/null)" || continue
              cgroup="''${cgroup#0::}"
              [ -n "$cgroup" ] || continue

              case " $seen_cgroups " in
                *" $cgroup "*) continue ;;
              esac
              seen_cgroups="$seen_cgroups $cgroup"

              cgdir="/sys/fs/cgroup$cgroup"
              [ -w "$cgdir/memory.reclaim" ] || continue

              current="$(cat "$cgdir/memory.current" 2>/dev/null || echo 0)"
              case "$current" in
                ""|*[!0-9]*) continue ;;
              esac
              [ "$current" -gt 0 ] || continue

              before_swap="$(cat "$cgdir/memory.swap.current" 2>/dev/null || echo 0)"
              before_mem="$current"

              # swappiness=max reclaims anonymous memory only, forcing it into
              # swap. EAGAIN is expected once there is nothing left to reclaim.
              printf '%s swappiness=max\n' "$current" \
                > "$cgdir/memory.reclaim" 2>/dev/null || true

              after_swap="$(cat "$cgdir/memory.swap.current" 2>/dev/null || echo "$before_swap")"
              after_mem="$(cat "$cgdir/memory.current" 2>/dev/null || echo 0)"

              log "swapped $(( (after_swap - before_swap) / 1048576 )) MiB of Spotify memory (memory $(( before_mem / 1048576 )) -> $(( after_mem / 1048576 )) MiB, cgroup $cgroup)"
              acted=1
            done <<< "$pids"

            if [ "$acted" -eq 0 ]; then
              log "could not find a writable Spotify memory cgroup; skipping swap"
            fi
          }

          close_spotify() {
            if busctl --user call "$mpris_name" "$mpris_path" \
              org.mpris.MediaPlayer2 Quit >/dev/null 2>&1; then
              log "asked Spotify to quit via MPRIS"
            else
              log "MPRIS quit failed; terminating Spotify process"
              pkill -u "$my_uid" -TERM -f "$spotify_pattern" >/dev/null 2>&1 || true
            fi
          }

          while true; do
            now="$(date +%s)"

            if ! spotify_running; then
              if [ "$last_state" != "stopped" ]; then
                log "Spotify is not running"
                last_state="stopped"
              fi
              idle_since=""
              swapped=0
            else
              playing_rc=0
              spotify_playing || playing_rc=$?

              if [ "$playing_rc" -eq 2 ]; then
                # Audio server unavailable: do not count this poll as idle.
                if [ "$last_state" != "audio-error" ]; then
                  log "could not query audio sink inputs; not updating idle timer"
                  last_state="audio-error"
                fi
              elif [ "$playing_rc" -eq 0 ]; then
                if [ "$last_state" != "playing" ]; then
                  log "Spotify is playing audio"
                  last_state="playing"
                fi
                idle_since=""
                swapped=0
              else
                if [ -z "$idle_since" ]; then
                  idle_since="$now"
                  swapped=0
                  log "Spotify is not playing audio; starting idle timer"
                fi
                last_state="idle"

                elapsed=$(( now - idle_since ))
                if [ "$elapsed" -ge "$idle_limit" ]; then
                  log "Spotify has not played audio for $(( elapsed / 60 )) minutes; closing it"
                  close_spotify
                  idle_since=""
                  swapped=0
                  last_state="closed"
                elif [ "$elapsed" -ge "$swap_limit" ] && [ "$swapped" -eq 0 ]; then
                  log "Spotify has not played audio for $(( elapsed / 60 )) minutes; swapping it out"
                  swap_out_spotify
                  swapped=1
                  last_state="swapped"
                fi
              fi
            fi

            sleep "$poll_interval"
          done
        '';
      };
    in
    {
      systemd.user.services.spotify-idle-close = {
        description = "Swap Spotify out after 5 minutes idle and close it after 15";
        wantedBy = [ "default.target" ];
        after = [
          "dbus.service"
          "pipewire.service"
          "pipewire-pulse.service"
        ];
        startLimitIntervalSec = 0;
        startLimitBurst = 0;

        serviceConfig = {
          ExecStart = "${spotifyIdleClose}/bin/spotify-idle-close";
          Restart = "always";
          RestartSec = 5;
        };
      };
    };
}
