// Decoders of lossless and Musepack files that iOS cannot open itself.
// One small interface over WavPack, Monkey's Audio and Musepack: open, read float samples, close.
#ifndef VOLNA_CODECS_H
#define VOLNA_CODECS_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum { VOLNA_WAVPACK = 1, VOLNA_APE = 2, VOLNA_MUSEPACK = 3 };

typedef struct {
    int32_t rate;
    int32_t channels;
    int32_t bits;
    /// Samples of one channel; 0 when unknown.
    int64_t frames;
} VolnaSoundInfo;

typedef struct VolnaSound VolnaSound;

/// NULL when the file cannot be opened.
VolnaSound *volna_sound_open(int32_t kind, const char *path, VolnaSoundInfo *info);
/// Interleaved samples between -1 and 1; returns how many frames were read, 0 at the end.
int32_t volna_sound_read(VolnaSound *sound, float *out, int32_t frames);
void volna_sound_close(VolnaSound *sound);

// each decoder, behind the interface above
void *volna_wv_open(const char *path, VolnaSoundInfo *info);
int32_t volna_wv_read(void *h, float *out, int32_t frames);
void volna_wv_close(void *h);
void *volna_ape_open(const char *path, VolnaSoundInfo *info);
int32_t volna_ape_read(void *h, float *out, int32_t frames);
void volna_ape_close(void *h);
void *volna_mpc_open(const char *path, VolnaSoundInfo *info);
int32_t volna_mpc_read(void *h, float *out, int32_t frames);
void volna_mpc_close(void *h);

#ifdef __cplusplus
}
#endif

#endif
