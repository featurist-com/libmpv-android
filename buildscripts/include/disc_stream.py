# Adapt the pinned mpv revision to read seekable loopback HTTP disc images.
# Disk folders and physical devices retain their existing code paths.
from pathlib import Path

def change(text, before, after):
    assert text.count(before) == 1, before
    return text.replace(before, after)

common = r"""
#include <libavformat/avio.h>
#include <libavutil/dict.h>
#include <limits.h>
#include <string.h>

static int open_loopback(AVIOContext **io, const char *path)
{
    AVDictionary *opts = NULL;
    av_dict_set(&opts, "rw_timeout", "12000000", 0);
    av_dict_set(&opts, "protocol_whitelist", "http,tcp", 0);
    int rc = avio_open2(io, path, AVIO_FLAG_READ, NULL, &opts);
    av_dict_free(&opts);
    return rc;
}
"""

dvd = Path("stream/stream_dvdnav.c")
s = change(dvd.read_text(), "struct priv {", common + """
struct priv {
    AVIOContext *disc_io;
    dvdnav_stream_cb disc_cb;""")
s = change(s, "static dvdnav_status_t nav_open(", """
static int disc_seek(void *opaque, uint64_t pos)
{
    struct priv *p = opaque;
    return pos <= INT64_MAX && avio_seek(p->disc_io, pos, SEEK_SET) == (int64_t)pos ? 0 : -1;
}

static int disc_read(void *opaque, void *buf, int n)
{
    struct priv *p = opaque;
    return avio_read(p->disc_io, buf, n);
}

static dvdnav_status_t nav_open(""")
s = change(s, "    return dvdnav_open2(dest, priv, &logger_cb, path);", """
    if (strstr(path, "http://127.0.0.1:") == path) {
        if (open_loopback(&priv->disc_io, path) < 0)
            return DVDNAV_STATUS_ERR;
        priv->disc_cb = (dvdnav_stream_cb){ .pf_seek = disc_seek, .pf_read = disc_read };
        return dvdnav_open_stream2(dest, priv, &logger_cb, &priv->disc_cb);
    }
    return dvdnav_open2(dest, priv, &logger_cb, path);""")
s = change(s, "    priv->dvdnav = NULL;", "    priv->dvdnav = NULL;\n    avio_closep(&priv->disc_io);")
dvd.write_text(s)

bd = Path("stream/stream_bluray.c")
s = change(bd.read_text(), "struct bluray_priv_s {", common + """
static int disc_blocks(void *opaque, void *buf, int lba, int blocks)
{
    AVIOContext *io = opaque;
    if (lba < 0 || blocks <= 0 || blocks > INT_MAX / 2048)
        return -1;
    int64_t pos = (int64_t)lba * 2048;
    if (avio_seek(io, pos, SEEK_SET) != pos)
        return -1;
    int n = avio_read(io, buf, blocks * 2048);
    return n < 0 ? -1 : n / 2048;
}

struct bluray_priv_s {
    AVIOContext *disc_io;""")
s = change(s, "        bd_close(priv->bd);\n    }", "        bd_close(priv->bd);\n    }\n    avio_closep(&priv->disc_io);")
s = change(s, "    int opened = bd_open_disc(bd, device_tmp, keyfile);", """
    int opened;
    if (strstr(device_tmp, "http://127.0.0.1:") == device_tmp) {
        opened = open_loopback(&b->disc_io, device_tmp) >= 0 &&
                 bd_open_stream(bd, b->disc_io, disc_blocks);
    } else {
        opened = bd_open_disc(bd, device_tmp, keyfile);
    }""")
bd.write_text(s)

