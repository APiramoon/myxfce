# extract ARCHIVE... - unpack common archive formats with libarchive's bsdtar (tar, zip, 7z, rar, ...)
function extract --description "Extract archives into the current directory"
    if test (count $argv) -eq 0
        echo "usage: extract ARCHIVE..." >&2
        return 2
    end
    if not command -q bsdtar
        echo "extract: bsdtar not found (package libarchive)" >&2
        return 1
    end
    for f in $argv
        if not test -f "$f"
            echo "extract: no such file: $f" >&2
            continue
        end
        bsdtar -xf "$f"; and echo "extracted: $f"
    end
end
