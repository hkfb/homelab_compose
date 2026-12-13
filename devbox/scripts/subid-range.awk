BEGIN {
    FS = ":"
}

FILENAME == ARGV[1] {
    if ($0 ~ /^[[:space:]]*(#|$)/) next
    if (NF != 3 || $2 !~ /^[0-9]+$/ || $3 !~ /^[0-9]+$/ || $3 == 0 || $2 + $3 > 4294967295) {
        print "Invalid subordinate ID entry: " $0 > "/dev/stderr"
        bad = 1
        next
    }
    count++
    owner[count] = $1
    first[count] = $2 + 0
    end[count] = $2 + $3
    next
}

$3 ~ /^[0-9]+$/ {
    ids[++id_count] = $3 + 0
}

END {
    for (i = 1; i <= count; i++) {
        if (owner[i] != "node" && owner[i] != node_id) continue
        for (j = 1; j <= count; j++) {
            if (i != j && first[i] < end[j] && first[j] < end[i]) {
                print "Overlapping subordinate ID ranges for node" > "/dev/stderr"
                bad = 1
            }
        }
        for (j = 1; j <= id_count; j++) {
            if (first[i] <= ids[j] && ids[j] < end[i]) {
                print "Subordinate ID range overlaps a local account ID" > "/dev/stderr"
                bad = 1
            }
        }
        if (end[i] - first[i] >= 65536) found = 1
    }
    if (bad) exit 1
    if (found) {
        print "existing"
    } else {
        candidate = 100000
        do {
            moved = 0
            for (i = 1; i <= count; i++) {
                if (candidate < end[i] && first[i] < candidate + 65536) {
                    candidate = end[i]
                    moved = 1
                }
            }
            for (i = 1; i <= id_count; i++) {
                if (candidate <= ids[i] && ids[i] < candidate + 65536) {
                    candidate = ids[i] + 1
                    moved = 1
                }
            }
        } while (moved && candidate + 65535 <= 4294967294)
        if (candidate + 65535 > 4294967294) {
            print "No subordinate ID range available" > "/dev/stderr"
            exit 1
        }
        printf "%.0f\n", candidate
    }
}
