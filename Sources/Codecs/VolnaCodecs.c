#include "VolnaCodecs.h"
#include <stdlib.h>
#include <string.h>
#include "wavpack.h"
#include <mpc/mpcdec.h>

struct VolnaSound {
    int32_t kind;
    int32_t channels;
    void *h;
};

static void close_inner(int32_t kind, void *h) {
    switch (kind) {
        case VOLNA_WAVPACK: volna_wv_close(h); break;
        case VOLNA_APE: volna_ape_close(h); break;
        case VOLNA_MUSEPACK: volna_mpc_close(h); break;
        default: break;
    }
}

VolnaSound *volna_sound_open(int32_t kind, const char *path, VolnaSoundInfo *info) {
    memset(info, 0, sizeof *info);
    void *h = NULL;
    switch (kind) {
        case VOLNA_WAVPACK: h = volna_wv_open(path, info); break;
        case VOLNA_APE: h = volna_ape_open(path, info); break;
        case VOLNA_MUSEPACK: h = volna_mpc_open(path, info); break;
        default: break;
    }
    if (!h) return NULL;
    if (info->channels < 1 || info->channels > 8 || info->rate < 1000) {
        close_inner(kind, h);
        return NULL;
    }
    VolnaSound *s = calloc(1, sizeof *s);
    s->kind = kind;
    s->channels = info->channels;
    s->h = h;
    return s;
}

int32_t volna_sound_read(VolnaSound *s, float *out, int32_t frames) {
    switch (s->kind) {
        case VOLNA_WAVPACK: return volna_wv_read(s->h, out, frames);
        case VOLNA_APE: return volna_ape_read(s->h, out, frames);
        case VOLNA_MUSEPACK: return volna_mpc_read(s->h, out, frames);
        default: return 0;
    }
}

void volna_sound_close(VolnaSound *s) {
    if (!s) return;
    close_inner(s->kind, s->h);
    free(s);
}

// MARK: - WavPack

typedef struct {
    WavpackContext *wpc;
    int channels, bits, isFloat;
    int32_t *buf;
    int32_t cap;
} WV;

void *volna_wv_open(const char *path, VolnaSoundInfo *info) {
    char error[128];
    WavpackContext *wpc = WavpackOpenFileInput(path, error, OPEN_WVC | OPEN_NORMALIZE, 0);
    if (!wpc) return NULL;
    WV *w = calloc(1, sizeof *w);
    w->wpc = wpc;
    w->channels = WavpackGetNumChannels(wpc);
    w->bits = WavpackGetBitsPerSample(wpc);
    w->isFloat = (WavpackGetMode(wpc) & MODE_FLOAT) != 0;
    info->rate = (int32_t)WavpackGetSampleRate(wpc);
    info->channels = w->channels;
    info->bits = w->bits;
    int64_t n = WavpackGetNumSamples64(wpc);
    info->frames = n > 0 ? n : 0;
    return w;
}

int32_t volna_wv_read(void *h, float *out, int32_t frames) {
    WV *w = h;
    int32_t need = frames * w->channels;
    if (w->cap < need) {
        free(w->buf);
        w->buf = malloc(sizeof(int32_t) * (size_t)need);
        w->cap = need;
    }
    uint32_t got = WavpackUnpackSamples(w->wpc, w->buf, (uint32_t)frames);
    int32_t total = (int32_t)got * w->channels;
    if (w->isFloat) {
        memcpy(out, w->buf, sizeof(float) * (size_t)total);
    } else {
        float scale = 1.0f / (float)(1u << (w->bits > 0 && w->bits <= 32 ? w->bits - 1 : 15));
        for (int32_t i = 0; i < total; i++) out[i] = (float)w->buf[i] * scale;
    }
    return (int32_t)got;
}

void volna_wv_close(void *h) {
    WV *w = h;
    if (!w) return;
    WavpackCloseFile(w->wpc);
    free(w->buf);
    free(w);
}

// MARK: - Musepack

typedef struct {
    mpc_reader reader;
    mpc_demux *demux;
    int channels;
    MPC_SAMPLE_FORMAT buf[MPC_DECODER_BUFFER_LENGTH];
    uint32_t have, at;
    int ended;
} MPC;

void *volna_mpc_open(const char *path, VolnaSoundInfo *info) {
    MPC *m = calloc(1, sizeof *m);
    if (mpc_reader_init_stdio(&m->reader, path) != MPC_STATUS_OK) {
        free(m);
        return NULL;
    }
    m->demux = mpc_demux_init(&m->reader);
    if (!m->demux) {
        mpc_reader_exit_stdio(&m->reader);
        free(m);
        return NULL;
    }
    mpc_streaminfo si;
    mpc_demux_get_info(m->demux, &si);
    m->channels = (int)si.channels;
    info->rate = (int32_t)si.sample_freq;
    info->channels = (int32_t)si.channels;
    info->bits = 0;
    mpc_int64_t n = mpc_streaminfo_get_length_samples(&si);
    info->frames = n > 0 ? n : 0;
    return m;
}

int32_t volna_mpc_read(void *h, float *out, int32_t frames) {
    MPC *m = h;
    int32_t done = 0;
    while (done < frames) {
        if (m->at >= m->have) {
            if (m->ended) break;
            mpc_frame_info fi;
            fi.buffer = m->buf;
            if (mpc_demux_decode(m->demux, &fi) != MPC_STATUS_OK || fi.bits == -1) {
                m->ended = 1;
                break;
            }
            m->have = fi.samples;
            m->at = 0;
            continue;
        }
        uint32_t take = m->have - m->at;
        if (take > (uint32_t)(frames - done)) take = (uint32_t)(frames - done);
        for (uint32_t i = 0; i < take * (uint32_t)m->channels; i++) {
#ifdef MPC_FIXED_POINT
            out[(size_t)done * m->channels + i] = (float)m->buf[m->at * m->channels + i] / (float)MPC_FIXED_POINT_SCALE;
#else
            out[(size_t)done * m->channels + i] = m->buf[m->at * m->channels + i];
#endif
        }
        m->at += take;
        done += (int32_t)take;
    }
    return done;
}

void volna_mpc_close(void *h) {
    MPC *m = h;
    if (!m) return;
    mpc_demux_exit(m->demux);
    mpc_reader_exit_stdio(&m->reader);
    free(m);
}
