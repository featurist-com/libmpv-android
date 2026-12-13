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

