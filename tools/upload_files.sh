#!/bin/sh
# Sends builds/files (made by tools/host_files.py) to the file host, Cloudflare R2. Needs one "npx wrangler login" first.
# Files never change once they are up, so browsers keep them for good. What is already there is skipped.
cd "$(dirname "$0")/../builds/files" || exit 1
BUCKET=bipolar-files
ADDRESS=https://files.spankylabs.com
find . -type f ! -name ".*" | sed 's#^\./##' | while read -r file; do
	if [ "$(curl -s -o /dev/null -w '%{http_code}' -I "$ADDRESS/$file")" = 200 ]; then
		echo "already there: $file"
		continue
	fi
	case "$file" in
		*.wasm) kind=application/wasm ;;
		*.js) kind=text/javascript ;;
		*) kind=application/octet-stream ;;
	esac
	npx --yes wrangler r2 object put "$BUCKET/$file" --file "$file" --content-type "$kind" \
		--cache-control "public, max-age=31536000, immutable" --remote < /dev/null || exit 1
done
