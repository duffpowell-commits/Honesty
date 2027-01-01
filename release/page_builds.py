#!/usr/bin/env python3
"""The two builds the download page holds, for the live update check: the one phones are told about and the one before it.

  release/page_builds.py <file>      writes "<before> <up>" there, or nothing if there is no build to update from yet

They come from the page's own record (put_up.py), never from file names: a newer APK can be up before phones are told
about it. Anything but a plain "no page yet" or "one build so far" is an error, so the check can't pass by not looking.
"""
import json, sys
import put_up


def two(site, tries=3):
    """(before, up), or None when there is nothing to update from yet."""
    for left in reversed(range(tries)):        # a build going up right now can change the page between two looks
        page = site.page()
        if page is None:
            return None
        s = put_up.state_of(page)
        up, before = s.get("up"), s.get("before")
        files = {"version.json": put_up.hashlib.sha256(put_up.told(up).encode()).hexdigest() if up else None}
        files.update((b["apk"], b["sha256"]) for b in (up, before) if b)
        wrong = [n for n, sum_ in files.items() if page["files"].get(n) != sum_]
        if not wrong:                          # only now is "one build so far" worth believing
            return (before["code"], up["code"]) if before else None
        if left:
            put_up.time.sleep(20 if tries == 3 else 0)
    raise put_up.Stop("the page's record and its files don't agree about %s" % ", ".join(wrong))


if __name__ == "__main__":
    try:
        found = two(put_up.GitHub())
    except (put_up.Trouble, put_up.Stop) as e:
        sys.exit("::error::%s" % e)
    open(sys.argv[1], "w").write("%d %d\n" % found if found else "")
    print("build %d, and %d before it" % found[::-1] if found else "no build to update from yet")
