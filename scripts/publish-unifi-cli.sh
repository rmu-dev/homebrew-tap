#!/usr/bin/env bash
set -euo pipefail

tag=${GITHUB_REF_NAME#publish/}
if [[ ! "$tag" =~ ^unifi-cli-v([0-9]+\.[0-9]+\.[0-9]+)-r([1-9][0-9]*)$ ]]; then
  echo "Unexpected release branch: $GITHUB_REF_NAME" >&2
  exit 1
fi
version=${BASH_REMATCH[1]}
revision=${BASH_REMATCH[2]}
archive=unifi-cli-macos-arm64.tar.gz
formula=Formula/unifi-cli.rb

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

tar -tzf "$archive" | sort > "$scratch/archive-files"
printf '%s\n' LICENSE unifi unifi-cli | diff - "$scratch/archive-files"
digest=$(sha256sum "$archive" | cut -d ' ' -f 1)

git fetch --no-tags origin main:refs/remotes/origin/main
current_revision=0
if git cat-file -e "origin/main:$formula" 2>/dev/null; then
  current_revision=$(git show "origin/main:$formula" | sed -n 's/^  revision \([0-9]*\)$/\1/p')
fi
latest=false
if (( revision >= current_revision )); then
  latest=true
fi

sed -e "s/@TAG@/$tag/g" -e "s/@VERSION@/$version/g" \
  -e "s/@SHA256@/$digest/g" -e "s/@REVISION@/$revision/g" \
  scripts/unifi-cli.rb.in > "$scratch/unifi-cli.rb"
ruby -c "$scratch/unifi-cli.rb"

if draft=$(gh release view "$tag" --json isDraft --jq .isDraft); then
  if gh release download "$tag" --pattern "$archive" --dir "$scratch"; then
    printf '%s  %s\n' "$digest" "$scratch/$archive" | sha256sum --check --status
  elif [[ "$draft" == true ]]; then
    gh release upload "$tag" "$archive"
  else
    echo "The published release is missing $archive." >&2
    exit 1
  fi
  if [[ "$draft" == true ]]; then
    gh release edit "$tag" --draft=false --latest="$latest"
  fi
else
  gh release create "$tag" "$archive" --target main --latest="$latest" \
    --title "UniFi CLI $version (build $revision)" --notes "Build for macOS ARM64."
fi

if [[ "$latest" == true ]]; then
  git switch --detach origin/main
  mkdir -p Formula
  cp "$scratch/unifi-cli.rb" "$formula"
  git add "$formula"
  if ! git diff --cached --quiet; then
    git -c user.name='github-actions[bot]' \
      -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
      commit -m "Update unifi-cli to $version (build $revision)"
    git push origin HEAD:main
  fi
else
  echo "Published build $revision. The formula already uses build $current_revision."
fi
git push origin ":refs/heads/$GITHUB_REF_NAME"
