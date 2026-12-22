# ================================================================
# pcopy / pmove — fast, verified folder copies between drives
# ================================================================
# pcopy [--all] SOURCE... DEST   copy, flush to disk, verify
# pmove [--all] SOURCE... DEST   same, then delete the originals (asks first)
#
# - Each SOURCE folder is copied INTO DEST (DEST/<name>), trailing slashes don't matter.
# - By default skips rebuildable dev folders (see _pcopy_excludes). --all copies everything.
# - exFAT/NTFS/FAT destinations get "-rt --modify-window=2" (they can't store Linux
#   permissions or symlinks); Linux filesystems get "-a".
# - Interrupted (or the drive disconnected)? Run the same command again — it resumes.

_pcopy_excludes=(node_modules .venv venv __pycache__ .next)

_pcopy_run() {
  local mode=$1; shift
  local all=0
  if [[ $1 == --all ]]; then all=1; shift; fi

  if (( $# < 2 )); then
    echo "Usage: p$mode [--all] SOURCE... DEST"
    echo "  --all  also copy ${(j:, :)_pcopy_excludes}"
    return 1
  fi

  local dest=${@[-1]}
  local -a srcs=("${@[1,-2]}")
  local s
  [[ -d $dest ]] || { echo "Destination folder does not exist: $dest"; return 1; }
  for s in "${srcs[@]}"; do
    [[ -e $s ]] || { echo "Not found: $s"; return 1; }
  done
  srcs=("${srcs[@]%/}") # "dir/" and "dir" both mean: copy the folder itself into DEST

  local fstype
  fstype=$(findmnt -no FSTYPE -T "$dest")
  local -a opts
  local linux_fs=1
  case $fstype in
    exfat | vfat | msdos | ntfs | ntfs3 | fuseblk) opts=(-rt --modify-window=2); linux_fs=0 ;;
    *) opts=(-a) ;;
  esac

  local -a excl=()
  local e
  (( all )) || for e in "${_pcopy_excludes[@]}"; do excl+=(--exclude="$e/"); done

  # exFAT/FAT/NTFS treat "README.md" and "readme.md" as the same file: one would silently overwrite the other
  if (( ! linux_fs )); then
    local -a prune_c=()
    (( all )) || for e in "${_pcopy_excludes[@]}"; do prune_c+=(-name "$e" -o); done
    local clashes
    if (( ${#prune_c} )); then
      clashes=$(command find "${srcs[@]}" \( "${prune_c[@]:0:-1}" \) -prune -o -print)
    else
      clashes=$(command find "${srcs[@]}")
    fi
    clashes=$(print -r -- "$clashes" | awk '{ k = tolower($0); n[k]++; p[k] = p[k] "\n    " $0 }
      END { for (k in n) if (n[k] > 1) print p[k] }')
    if [[ -n $clashes ]]; then
      echo "!! $fstype ignores upper/lower case, so these names would overwrite each other:"
      print -r -- "$clashes" | grep -v '^$' | head -40
      echo "!! Rename them so each name is unique ignoring case (e.g. readme.md -> readme-2.md), then run again."
      echo "!! Nothing was copied."
      return 1
    fi
  fi

  echo "==> Copying to $dest ($fstype)"
  (( all )) || echo "    skipping: ${(j:, :)_pcopy_excludes}   (use --all to include)"
  if ! rsync "${opts[@]}" "${excl[@]}" --info=progress2,nonreg0 -- "${srcs[@]}" "$dest/"; then
    echo "!! Copy failed or was interrupted. Run the same command again to resume."
    return 1
  fi

  echo "==> Writing everything to disk"
  sync -f "$dest"

  echo "==> Verifying (comparing file contents)"
  local diffs
  diffs=$(rsync "${opts[@]}" "${excl[@]}" -n --checksum --itemize-changes --info=nonreg0 -- "${srcs[@]}" "$dest/")
  if [[ -n $diffs ]]; then
    # Same size + date but different content isn't recopied by a normal pass, so recopy by checksum
    echo "!! $(print -r -- "$diffs" | wc -l) file(s) differ, recopying them by content"
    rsync "${opts[@]}" "${excl[@]}" --checksum --info=nonreg0 -- "${srcs[@]}" "$dest/"
    sync -f "$dest"
    diffs=$(rsync "${opts[@]}" "${excl[@]}" -n --checksum --itemize-changes --info=nonreg0 -- "${srcs[@]}" "$dest/")
    if [[ -n $diffs ]]; then
      echo "!! Still different after recopying (check the drive's health, or a file changed during the copy):"
      print -r -- "$diffs" | head -20
      return 1
    fi
  fi
  echo "==> Verified: all files match"

  [[ $mode == move ]] || return 0

  # Symlinks can't be stored on exFAT/NTFS — warn before they're deleted with the source
  local nlinks=0
  if (( ! linux_fs )); then
    local -a prune=()
    (( all )) || for e in "${_pcopy_excludes[@]}"; do prune+=(-name "$e" -o); done
    if (( ${#prune} )); then
      nlinks=$(command find "${srcs[@]}" \( "${prune[@]:0:-1}" \) -prune -o -type l -print | wc -l)
    else
      nlinks=$(command find "${srcs[@]}" -type l | wc -l)
    fi
  fi

  echo
  echo "About to PERMANENTLY delete:"
  printf '  %s\n' "${srcs[@]}"
  (( all )) || echo "  (including any ${(j:, :)_pcopy_excludes} folders inside, which were NOT copied)"
  (( nlinks > 0 )) && echo "  (and $nlinks symlink(s) that $fstype can't store, so they were NOT copied)"
  if ! read -q "?Delete the originals? [y/N] "; then
    echo
    echo "Kept the originals."
    return 0
  fi
  echo
  command rm -rf -- "${srcs[@]}" && echo "==> Originals deleted"
}

pcopy() { _pcopy_run copy "$@"; }
pmove() { _pcopy_run move "$@"; }
