# Validate live boot entries while ignoring comments and unrelated utilities.
$1 ~ /^(linux|linuxefi|kernel)$/ && $2 ~ /^\/live\// {
    if (pending || $2 != "/live/vmlinuz") invalid = 1
    pending = 1
    kernels++
}
$1 ~ /^(initrd|initrdefi)$/ && $2 ~ /^\/live\// {
    if (!pending || $2 != "/live/initrd.img") invalid = 1
    pending = 0
    initrds++
}
END {
    if (invalid || pending || kernels < 1 || kernels != initrds) {
        print "Invalid live kernel or initrd directive in " FILENAME > "/dev/stderr"
        exit 1
    }
    print "Verified " kernels " live kernel and initrd pairs"
}
