# usage: share <file-or-folder> [days, max 7]
src="${1:?usage: share <file-or-folder> [days]}"
days="${2:-7}"

# B2 credentials from pass — nothing written to rclone.conf
export RCLONE_CONFIG_B2SHARE_TYPE=b2
export RCLONE_CONFIG=""
entry="$(pass show keep/backblaze)"
RCLONE_CONFIG_B2SHARE_ACCOUNT="$(sed -n 1p <<<"$entry")"
RCLONE_CONFIG_B2SHARE_KEY="$(sed -n 2p <<<"$entry")"
export RCLONE_CONFIG_B2SHARE_ACCOUNT RCLONE_CONFIG_B2SHARE_KEY

bucket="b2share:teckie1-share"
name="$(basename "$src")"

if [ -d "$src" ]; then
  name="$name.zip"
  (cd "$(dirname "$src")" && zip -r -0 - "$(basename "$src")") |
    rclone rcat --progress "$bucket/$name"
else
  rclone copyto --progress "$src" "$bucket/$name"
fi

rclone link --b2-download-auth-duration "${days}d" "$bucket/$name"
