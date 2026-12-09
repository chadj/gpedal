#!/usr/bin/env bash
#
# Build the site and publish dist/ to the gh-pages branch (GitHub Pages).
#
# The gh-pages branch is checked out as a git worktree in ./public
# (gitignored). It is created automatically on first run.
#
# Requires src/lib/oauth.js (gitignored; see src/lib/oauth.sample.js).

set -euo pipefail

cd "$(dirname "$0")"

PUBLIC_DIR=public
PAGES_BRANCH=gh-pages

if [[ ! -f src/lib/oauth.js ]]; then
  echo "error: src/lib/oauth.js is missing (copy src/lib/oauth.sample.js and fill it in)" >&2
  exit 1
fi

# Only deploy committed code, so the live site always matches a known commit.
# dist/ is build output (rebuilt below), so changes there don't count.
if [[ -n "$(git status --porcelain --untracked-files=no -- . ':!dist')" ]]; then
  echo "error: working tree has uncommitted changes; commit or stash them first" >&2
  exit 1
fi

# Set up the gh-pages worktree if needed.
if [[ ! -e "$PUBLIC_DIR" ]]; then
  git fetch origin "$PAGES_BRANCH"
  git worktree add -B "$PAGES_BRANCH" "$PUBLIC_DIR" "origin/$PAGES_BRANCH"
fi

# Safety check: $PUBLIC_DIR must be its own worktree on gh-pages. If it isn't,
# git commands run inside it would act on the main repo instead.
if [[ "$(git -C "$PUBLIC_DIR" rev-parse --show-toplevel)" != "$(cd "$PUBLIC_DIR" && pwd -P)" ]]; then
  echo "error: $PUBLIC_DIR is not a git worktree; remove it and re-run" >&2
  exit 1
fi
if [[ "$(git -C "$PUBLIC_DIR" symbolic-ref --short HEAD)" != "$PAGES_BRANCH" ]]; then
  echo "error: $PUBLIC_DIR is not on the $PAGES_BRANCH branch" >&2
  exit 1
fi

git -C "$PUBLIC_DIR" pull --ff-only origin "$PAGES_BRANCH"

npm run build

rsync -a --delete --exclude .git --exclude .DS_Store dist/ "$PUBLIC_DIR/"

# Cache-bust the bundle with the commit being deployed.
rev="$(git rev-parse --short HEAD)"
perl -pi -e "s/bundle\\.js\\?v=[^\"]*/bundle.js?v=$rev/" "$PUBLIC_DIR/index.html"

git -C "$PUBLIC_DIR" add --all
if git -C "$PUBLIC_DIR" diff --cached --quiet; then
  echo "Nothing changed; site is already up to date."
  exit 0
fi
git -C "$PUBLIC_DIR" commit -m "Public site update ($rev)"
git -C "$PUBLIC_DIR" push origin "$PAGES_BRANCH"

echo "Deployed $rev to $PAGES_BRANCH."
if [[ -n "$(git status --porcelain --untracked-files=no dist)" ]]; then
  echo "Note: the build changed dist/ on $(git branch --show-current); commit it if you want it tracked."
fi
